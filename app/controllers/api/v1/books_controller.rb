module Api
  module V1
    class BooksController < BaseController
      def index
        books = Book.page(params[:page])

        render json: {
          data: books,
          meta: {
            current_page: books.current_page,
            next_page: books.next_page,
            prev_page: books.prev_page,
            total_pages: books.total_pages,
            total_count: books.total_count
          }
        }
      end
    end
  end
end
