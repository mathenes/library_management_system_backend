class Borrowing < ApplicationRecord
  DefaultBorrowingPeriod = 14.days

  belongs_to :user
  belongs_to :book

  # Scopes
  scope :active, -> { where(returned_at: nil) }
  scope :for_book, ->(book_id) { where(book_id: book_id) }
  scope :for_user, ->(user_id) { where(user_id: user_id) }
  scope :due_today, -> { where(due_date: Date.current.beginning_of_day..Date.current.end_of_day) }
  scope :overdue, -> { where("due_date < ?", Date.current.beginning_of_day) }

  # Validations
  validate :book_available, on: :create
  validate :user_has_not_borrowed_book, on: :create

  # Callbacks
  before_create :set_due_date
  after_create :decrement_book_copies

  private

  def book_available
    return unless book.present?

    if book.total_copies <= 0
      errors.add(:book, "is not available for borrowing (no copies available)")
    end
  end

  def user_has_not_borrowed_book
    return unless user.present? && book.present?

    if Borrowing.active.for_user(user_id).for_book(book_id).exists?
      errors.add(:base, "You have already borrowed this book and haven't returned it yet")
    end
  end

  def set_due_date
    self.due_date = Time.current + DefaultBorrowingPeriod
  end

  def decrement_book_copies
    book.decrement!(:total_copies)
  rescue ActiveRecord::StatementInvalid => e
    # If the database constraint is violated (race condition scenario)
    # Add an error and abort the transaction
    if e.message.include?("books_total_copies_check")
      errors.add(:book, "is not available for borrowing (no copies available)")
      raise ActiveRecord::Rollback
    else
      raise # Re-raise if it's a different database error
    end
  end
end
