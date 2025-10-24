module Api
  module V1
    class RegistrationsController < Devise::SessionsController
      # POST /api/v1/sign_up
      def create
        user = User.new(user_params)
        if user.save
          render json: { id: user.id, email: user.email, role: user.role }, status: :created
        else
          render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def user_params
        params.permit(:email, :password, :password_confirmation, :role)
      end
    end
  end
end
