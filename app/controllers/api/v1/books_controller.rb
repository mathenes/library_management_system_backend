module Api
  module V1
    class BooksController < BaseController
      before_action :authenticate_librarian!, only: [ :create, :update, :destroy ]

      def index
        books = Book.page(params[:page]).per(per_page)

        render json: BookSerializer.new(books).serializable_hash.merge(meta: pagination_metadata(books))
      end

      def create
        book = Book.new(book_params)
        if book.save
          render json: BookSerializer.new(book).serializable_hash
        else
          render json: { errors: book.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        book = Book.find(params[:id])
        if book.update(book_params)
          render json: BookSerializer.new(book).serializable_hash
        else
          render json: { errors: book.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        book = Book.find(params[:id])
        if book.destroy
          head :ok
        else
          render json: { errors: book.errors.full_messages }, status: :unprocessable_content
        end
      end

      private

      def book_params
        params.require(:book).permit(:title, :author, :genre, :isbn, :total_copies)
      end
    end
  end
end
