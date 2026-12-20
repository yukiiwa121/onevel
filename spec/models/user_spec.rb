require 'rails_helper'

RSpec.describe User, type: :model do
  let(:password) { "TestPassword123" }

  let(:user) do
    User.new(
      name: "テストユーザー",
      email: "test@example.com",
      password: password,
      password_confirmation: password
    )
  end

  describe "基本バリデーション" do
    it "正常なユーザーデータは有効である" do
      expect(user).to be_valid
    end
  end

  describe "名前のバリデーション" do
    [ nil, "", "   " ].each do |value|
      it "名前が#{value.inspect}の場合は無効である" do
        user.name = value

        expect(user).not_to be_valid
        expect(user.errors[:name]).to include(
          "can't be blank"
        )
      end
    end

    it "名前が50文字の場合は有効である" do
      user.name = "あ" * 50

      expect(user).to be_valid

      user.save!

      expect(user.reload.name.length).to eq(50)
    end

    it "名前が51文字の場合は無効である" do
      user.name = "あ" * 51

      expect(user).not_to be_valid
      expect(user.errors[:name]).not_to be_empty
    end
  end

  describe "メールアドレスのバリデーション" do
    [ nil, "", "   " ].each do |value|
      it "メールアドレスが#{value.inspect}の場合は無効である" do
        user.email = value

        expect(user).not_to be_valid
        expect(user.errors[:email]).to include(
          "can't be blank"
        )
      end
    end

    [
      "user@example.com",
      "user.name@example.co.jp",
      "user+test@example.com"
    ].each do |value|
      it "#{value.inspect}は有効である" do
        user.email = value

        expect(user).to be_valid
      end
    end

    [
      "invalid",
      "user@",
      "@example.com",
      "user name@example.com"
    ].each do |value|
      it "#{value.inspect}は無効である" do
        user.email = value

        expect(user).not_to be_valid
        expect(user.errors[:email]).to include(
          "is invalid"
        )
      end
    end

    it "メールアドレスが255文字の場合は有効である" do
      domain = [
        "b" * 63,
        "c" * 63,
        "d" * 59,
        "com"
      ].join(".")

      user.email = "#{'a' * 63}@#{domain}"

      expect(user.email.length).to eq(255)
      expect(user).to be_valid

      user.save!

      expect(user.reload.email.length).to eq(255)
    end

    it "メールアドレスが256文字の場合は無効である" do
      domain = [
        "b" * 63,
        "c" * 63,
        "d" * 59,
        "com"
      ].join(".")

      user.email = "#{'a' * 64}@#{domain}"

      expect(user.email.length).to eq(256)
      expect(user).not_to be_valid
      expect(user.errors[:email]).to include(
        "is too long (maximum is 255 characters)"
      )
    end

    it "同じメールアドレスは重複登録できない" do
      user.save!

      another_user = User.new(
        name: "別のユーザー",
        email: user.email,
        password: password
      )

      expect(another_user).not_to be_valid
      expect(another_user.errors[:email]).to include(
        "has already been taken"
      )
    end
  end

  describe "メールアドレスの正規化" do
    it "メールアドレスの前後の空白が除去される" do
      user.email = "  test@example.com  "

      user.save!

      expect(user.reload.email).to eq(
        "test@example.com"
      )
    end

    it "メールアドレスが小文字に変換される" do
      user.email = "TestUser@Example.COM"

      user.save!

      expect(user.reload.email).to eq(
        "testuser@example.com"
      )
    end

    it "大文字・小文字や前後の空白が異なっても重複登録できない" do
      user.save!

      another_user = User.new(
        name: "別のユーザー",
        email: "  TEST@EXAMPLE.COM  ",
        password: password
      )

      expect(another_user).not_to be_valid
      expect(another_user.errors[:email]).to include(
        "has already been taken"
      )
    end
  end

  describe "パスワードのバリデーション" do
    it "新規登録時にパスワードが未指定の場合は無効である" do
      record = User.new(
        name: "テストユーザー",
        email: "test@example.com"
      )

      expect(record).not_to be_valid
      expect(record.errors[:password]).not_to be_empty
    end

    it "空文字のパスワードは無効である" do
      record = User.new(
        name: "テストユーザー",
        email: "test@example.com",
        password: "",
        password_confirmation: ""
      )

      expect(record).not_to be_valid
      expect(record.errors[:password]).not_to be_empty
    end

    it "パスワードが9文字の場合は無効である" do
      user.assign_attributes(
        password: "a" * 9,
        password_confirmation: "a" * 9
      )

      expect(user).not_to be_valid
      expect(user.errors[:password]).to include(
        "is too short (minimum is 10 characters)"
      )
    end

    it "パスワードが10文字の場合は有効である" do
      user.assign_attributes(
        password: "a" * 10,
        password_confirmation: "a" * 10
      )

      expect(user).to be_valid

      user.save!

      expect(user.reload.authenticate("a" * 10)).to eq(user)
    end

    it "パスワードが72バイトの場合は有効である" do
      value = "a" * 72

      user.assign_attributes(
        password: value,
        password_confirmation: value
      )

      expect(user).to be_valid

      user.save!

      expect(user.reload.authenticate(value)).to eq(user)
    end

    it "パスワードが73バイトの場合は無効である" do
      value = "a" * 73

      user.assign_attributes(
        password: value,
        password_confirmation: value
      )

      expect(user).not_to be_valid
      expect(user.errors[:password]).not_to be_empty
    end

    it "72バイトを超えるマルチバイト文字のパスワードは無効である" do
      value = "あ" * 25

      expect(value.length).to eq(25)
      expect(value.bytesize).to eq(75)

      user.assign_attributes(
        password: value,
        password_confirmation: value
      )

      expect(user).not_to be_valid
      expect(user.errors[:password]).not_to be_empty
    end

    it "パスワード確認が一致しない場合は無効である" do
      user.password_confirmation = "DifferentPassword123"

      expect(user).not_to be_valid
      expect(
        user.errors[:password_confirmation]
      ).not_to be_empty
    end

    it "パスワード確認が未指定でもモデルでは有効である" do
      user.password_confirmation = nil

      expect(user).to be_valid
    end
  end

  describe "パスワードの保存・認証・更新" do
    before do
      user.save!
    end

    it "パスワードがハッシュ化されて保存される" do
      user.reload

      expect(user.password_digest).to be_present
      expect(user.password_digest).not_to eq(password)

      expect(
        BCrypt::Password.new(user.password_digest)
      ).to eq(password)

      expect(User.column_names).not_to include("password")
      expect(User.column_names).not_to include(
        "password_confirmation"
      )
    end

    it "正しいパスワードで認証できる" do
      expect(
        user.reload.authenticate(password)
      ).to eq(user)
    end

    it "誤ったパスワードでは認証できない" do
      expect(
        user.reload.authenticate("WrongPassword123")
      ).to be false
    end

    it "パスワードを変更せずに名前を更新できる" do
      record = User.find(user.id)
      original_digest = record.password_digest

      expect(record.password).to be_nil

      record.update!(
        name: "更新後のユーザー名"
      )

      expect(record.reload.name).to eq(
        "更新後のユーザー名"
      )
      expect(record.password_digest).to eq(
        original_digest
      )
      expect(record.authenticate(password)).to eq(record)
    end

    it "パスワードを変更すると新しいパスワードで認証できる" do
      new_password = "NewPassword123"
      original_digest = user.password_digest

      user.update!(
        password: new_password,
        password_confirmation: new_password
      )

      user.reload

      expect(user.password_digest).not_to eq(
        original_digest
      )
      expect(user.authenticate(password)).to be false
      expect(user.authenticate(new_password)).to eq(user)
    end
  end

  describe "roleの検証" do
    it "roleを指定しない場合はmemberで保存される" do
      expect(user.role).to eq("member")

      user.save!

      expect(user.reload.role).to eq("member")
      expect(user.role_member?).to be true
      expect(user.role_operator?).to be false
      expect(user.role_admin?).to be false
    end

    it "roleのenum定義が正しい" do
      expect(User.roles).to eq(
        {
          "member" => 0,
          "operator" => 1,
          "admin" => 2
        }
      )
    end

    %w[member operator admin].each do |role|
      it "#{role}の権限判定が正しい" do
        user.role = role

        expect(user).to be_valid

        user.save!
        user.reload

        expect(user.role).to eq(role)

        expect(user.role_member?).to eq(
          role == "member"
        )
        expect(user.role_operator?).to eq(
          role == "operator"
        )
        expect(user.role_admin?).to eq(
          role == "admin"
        )
      end
    end

    [ nil, "", "invalid", -1, 3 ].each do |value|
      it "roleが#{value.inspect}の場合は無効である" do
        user.role = value

        expect(user).not_to be_valid
        expect(user.errors[:role]).to include(
          "is not included in the list"
        )
      end
    end
  end
end
