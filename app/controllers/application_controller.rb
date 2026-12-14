class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  include Pundit::Authorization
  
  allow_browser versions: :modern

  protect_from_forgery with: :exception

  rescue_from ActionController::InvalidAuthenticityToken do
    render json: { error: "CSRFトークンが無効です" },
           status: :unprocessable_content
  end

  rescue_from Pundit::NotAuthorizedError do
    render json: {
      error: "この操作を行う権限がありません"},
      status: :forbidden
  end

  rescue_from ActionController::BadRequest do |e|
   render json: {
    error: "リクエストの形式が正しくありません",
    errors: [
      {
        field: "request",
        message: e.message}
        ]
      }, status: :bad_request
  end
    
  rescue_from ActionController::ParameterMissing do |e|
   render json: {
    error: "必須パラメータが不足しています",
    errors: [
      {
        field: e.param.to_s,
        message: "必須パラメータを指定してください"}
        ]
      }, status: :bad_request
  end

  private

  def current_user
    return nil unless session[:user_id]

    @current_user ||= User.find_by(id: session[:user_id])
  end

end
