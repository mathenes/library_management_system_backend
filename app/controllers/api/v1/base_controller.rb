module Api
  module V1
    class BaseController < ActionController::API
      include ActionController::Cookies
      include TokenAuthenticatable
      include PaginationMetadata

      before_action :authenticate_api_user!

      attr_reader :current_api_user

      private

      def authenticate_api_user!
        token = token_from_cookie
        return render_unauthorized unless token.present?

        user = ApiToken.find_user(token)
        if user
          @current_api_user = user
        else
          render_unauthorized
        end
      end

      def render_unauthorized
        render json: { error: "Unauthorized" }, status: :unauthorized
      end
    end
  end
end
