module Api
  module V1
    class SessionsController < Devise::SessionsController
      include ActionController::Cookies
      include Api::V1::TokenAuthenticatable

      # Skip Devise's verify_signed_out_user since we're using tokens
      skip_before_action :verify_signed_out_user, only: :destroy

      # POST /api/v1/sign_in
      def create
        user = User.find_for_authentication(email: params[:email])
        if user&.valid_password?(params[:password])
          raw_token = ApiToken.generate_for_user!(user)
          set_token_cookie(raw_token)
          render json: { message: "Signed in successfully" }, status: :created
        else
          render json: { error: "Invalid email or password" }, status: :unauthorized
        end
      end

      # DELETE /api/v1/sign_out
      def destroy
        token = token_from_cookie
        user = ApiToken.find_user(token)
        if user
          ApiToken.clear_for_user!(user)
          remove_token_cookie
          head :no_content
        else
          render json: { error: "Invalid token" }, status: :unauthorized
        end
      end
    end
  end
end
