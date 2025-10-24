# frozen_string_literal: true

module Api
  module V1
    class BorrowingSerializer
      include JSONAPI::Serializer

      set_type :borrowing
      set_id :id

      attributes :id, :user_id, :book_id

      attribute :due_date do |borrowing|
        borrowing.due_date&.iso8601
      end

      attribute :returned_at do |borrowing|
        borrowing.returned_at&.iso8601
      end

      attribute :created_at do |borrowing|
        borrowing.created_at&.iso8601
      end

      attribute :updated_at do |borrowing|
        borrowing.updated_at&.iso8601
      end

      # Optional: include related book and user data
      belongs_to :book, serializer: BookSerializer
      belongs_to :user, serializer: UserSerializer
    end
  end
end
