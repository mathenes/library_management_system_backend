# frozen_string_literal: true

module Api
  module V1
    module PaginationMetadata
      extend ActiveSupport::Concern

      MAX_PER_PAGE = 100
      DEFAULT_PER_PAGE = 10

      private

      def pagination_metadata(resource)
        {
          current_page: resource.current_page,
          next_page: resource.next_page,
          prev_page: resource.prev_page,
          total_pages: resource.total_pages,
          total_count: resource.total_count,
          per_page: resource.limit_value
        }
      end

      def per_page
        per = params[:per_page].to_i
        return DEFAULT_PER_PAGE if per <= 0
        [ per, MAX_PER_PAGE ].min
      end
    end
  end
end
