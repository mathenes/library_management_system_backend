module Api
  module V1
    class BorrowingsController < BaseController
      before_action :authenticate_librarian!, only: [ :create ]

      def create
        borrowing = Borrowing.new(borrowing_params)

        if borrowing.save
          render json: BorrowingSerializer.new(borrowing).serializable_hash
        else
          render json: { errors: borrowing.errors.full_messages }, status: :unprocessable_content
        end
      end

      private

      def borrowing_params
        params.require(:borrowing).permit(:book_id, :user_id)
      end
    end
  end
end
