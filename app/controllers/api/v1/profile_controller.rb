module Api
  module V1
    class ProfileController < BaseController
      def show
        render json: UserSerializer.new(current_api_user).serializable_hash
      end
    end
  end
end
