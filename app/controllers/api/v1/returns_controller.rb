module Api
  module V1
    class ReturnsController < BaseController
      before_action :authenticate_librarian!, only: [ :update ]

      def update
        borrowing = Borrowing.find(params[:borrowing_id])
        ReturnBookService.new(borrowing).call

        render json: {
          message: "Book returned successfully",
          borrowing: {
            id: borrowing.id,
            returned_at: borrowing.returned_at
          }
        }, status: :ok
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Borrowing not found" }, status: :not_found
      rescue ReturnBookService::BookAlreadyReturned
        render json: { error: "This book has already been returned" }, status: :unprocessable_content
      rescue ActiveRecord::RecordInvalid => e
        render json: { error: "Failed to return book", details: e.record.errors.full_messages }, status: :unprocessable_content
      end
    end
  end
end
