require 'rails_helper'
require 'securerandom'
require 'timeout'

RSpec.describe "Dog Profiles API concurrency", type: :request do
  self.use_transactional_tests = false

  let(:password) { "TestPassword123" }

  before do
    unless Rails.env.test?
      raise "テスト環境でのみ実行できます"
    end

    @test_identifier = SecureRandom.hex(8)

    @member = User.create!(
      name: "排他制御テストユーザー",
      email: "concurrency-#{@test_identifier}@example.com",
      password: password,
      password_confirmation: password,
      role: :member
    )

    @dog_breed = DogBreed.create!(
      name: "排他制御テスト犬種-#{@test_identifier}",
      size: :large
    )

    2.times do |index|
      @member.dog_profiles.create!(
        name: "登録済み愛犬#{index + 1}",
        dog_breed: @dog_breed,
        birthday: Date.new(2020, 5, 1)
      )
    end
  end

  after do
    @member&.destroy!
    @dog_breed&.destroy!
  end

  def create_session
    session = ActionDispatch::Integration::Session.new(
      Rails.application
    )

    session.post(
      "/api/v1/login",
      params: {
        email: @member.email,
        password: password
      },
      as: :json
    )

    expect(session.response.status).to eq(200)

    session
  end

  it "同時に登録しても愛犬プロフィールは3頭を超えない" do
    expect(@member.dog_profiles.count).to eq(2)

    sessions = Array.new(2) { create_session }

    ready_queue = Queue.new
    start_queue = Queue.new

    threads = []

    begin
      sessions.each_with_index do |session, index|
        threads << Thread.new do
          Rails.application.executor.wrap do
            ActiveRecord::Base.connection_pool.with_connection do
              ready_queue << true

              start_queue.pop

              session.post(
                "/api/v1/dog_profiles",
                params: {
                  dog_profile: {
                    name: "同時登録愛犬#{index + 1}",
                    dog_breed_id: @dog_breed.id,
                    birthday: "2020-05-01"
                  }
                },
                as: :json
              )

              {
                status: session.response.status,
                body: JSON.parse(session.response.body)
              }
            end
          end
        end
      end

      results = Timeout.timeout(15) do
        2.times { ready_queue.pop }

        2.times { start_queue << true }

        threads.map(&:value)
      end

      expect(
        results.map { |result| result[:status] }
      ).to contain_exactly(201, 422)

      failed_result = results.find do |result|
        result[:status] == 422
      end

      expect(failed_result[:body]["errors"]).to include(
        a_hash_including(
          "field" => "base",
          "message" => "愛犬プロフィールは最大3頭まで登録できます"
        )
      )

      expect(
        DogProfile.where(user_id: @member.id).count
      ).to eq(3)
    ensure
      threads.each do |thread|
        thread.kill if thread.alive?
      end

      threads.each(&:join)
    end
  end
end
