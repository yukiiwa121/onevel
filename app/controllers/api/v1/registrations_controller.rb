module Api
  module V1
    class RegistrationsController < ApplicationController
      def create
        response.headers["Cache-Control"] = "no-store"

        # ログイン済みユーザーの登録を拒否
        if current_user
          return render json: {
            error: "すでにログインしています"
          }, status: :forbidden
        end

        user = User.new(registration_params)
        user.role = :member

        # パスワード確認の必須チェック
        if user.password_confirmation.blank?
          user.valid?
          user.errors.add(:password_confirmation, :blank)
          return render_registration_errors(user)
        end

        if user.save
          reset_session
          session[:user_id] = user.id

          render json: {
            message: "会員登録が完了しました",
            user: {
              id: user.id,
              name: user.name,
              email: user.email,
              role: user.role
            }
          }, status: :created
        else
          render_registration_errors(user)
        end
      rescue ActiveRecord::RecordNotUnique
        render json: {
          error: "会員登録に失敗しました",
          errors: [
            {
              field: "email",
              message: "このメールアドレスはすでに登録されています"
            }
          ]
        }, status: :unprocessable_content
      end

      private

      def registration_params
        params.expect(
          user: [
            :name,
            :email,
            :password,
            :password_confirmation
          ]
        )
      end

      def render_registration_errors(user)
        render json: {
          error: "会員登録に失敗しました",
          errors: user.errors.map do |error|
            {
              field: error.attribute.to_s,
              message: error.message
            }
          end
        }, status: :unprocessable_content
      end
    end
  end
end
