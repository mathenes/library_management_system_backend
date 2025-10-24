module Api
  module V1
    class ReturnsController < BaseController
      before_action :authenticate_librarian!, only: [ :update ]

      def update
        borrowing = Borrowing.find(params[:borrowing_id])

        if borrowing.returned_at.present?
          render json: {
            error: "This book has already been returned"
          }, status: :unprocessable_entity
          return
        end

        ActiveRecord::Base.transaction do
          borrowing.update!(returned_at: Time.current)
          borrowing.book.increment!(:total_copies)
        end

        render json: {
          message: "Book returned successfully",
          borrowing: {
            id: borrowing.id,
            returned_at: borrowing.returned_at
          }
        }, status: :ok
      rescue ActiveRecord::RecordNotFound
        render json: {
          error: "Borrowing not found"
        }, status: :not_found
      rescue ActiveRecord::RecordInvalid => e
        render json: {
          error: "Failed to return book",
          details: e.record.errors.full_messages
        }, status: :unprocessable_entity
      end
    end
  end
end
