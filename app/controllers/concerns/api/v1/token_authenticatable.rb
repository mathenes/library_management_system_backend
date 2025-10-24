module Api
  module V1
    module TokenAuthenticatable
      extend ActiveSupport::Concern

      def set_token_cookie(token)
        cookies.encrypted[:api_token] = {
          value: token,
          httponly: true,
          secure: Rails.env.production?,  # true in production, false in development
          same_site: :lax,
          expires: ApiToken::API_TOKEN_TTL.from_now
        }
      end

      def remove_token_cookie
        cookies.delete(:api_token)
      end

      def token_from_cookie
        cookies.encrypted[:api_token]
      end
    end
  end
end
