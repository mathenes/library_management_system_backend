module Api
  module V1
    class SearchController < BaseController
      def index
        books = Book.search(params[:query]).page(params[:page]).per(per_page)

        render json: BookSerializer.new(books).serializable_hash.merge(meta: pagination_metadata(books))
      end
    end
  end
end
