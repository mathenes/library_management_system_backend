class ReturnBookService
  class BookAlreadyReturned < StandardError; end

  def initialize(borrowing)
    @borrowing = borrowing
  end

  def call
    raise BookAlreadyReturned if @borrowing.returned_at.present?

    ActiveRecord::Base.transaction do
      @borrowing.update!(returned_at: Time.current)
      @borrowing.book.increment!(:total_copies)
    end

    @borrowing
  end
end
