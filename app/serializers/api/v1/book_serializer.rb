# frozen_string_literal: true

module Api
  module V1
    class BookSerializer
      include JSONAPI::Serializer

      set_type :book
      set_id :id

      attributes :id, :title, :author, :genre, :isbn, :total_copies

      attribute :created_at do |book|
        book.created_at&.iso8601
      end

      attribute :updated_at do |book|
        book.updated_at&.iso8601
      end
    end
  end
end
