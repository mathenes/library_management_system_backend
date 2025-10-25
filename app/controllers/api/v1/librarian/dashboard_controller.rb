module Api
  module V1
    module Librarian
      class DashboardController < BaseController
        before_action :authenticate_librarian!

        def index
          render json: {
            total_books: total_books_in_collection,
            total_borrowed_books: total_borrowed_books,
            books_due_today: books_due_today_count,
            members_with_overdue_books: members_with_overdue_books
          }
        end

        private

        def total_books_in_collection
          # Sum total_copies + borrowed books to get the actual collection size
          Book.sum(:total_copies) + Borrowing.active.count
        end

        def total_borrowed_books
          Borrowing.active.count
        end

        def books_due_today_count
          Borrowing.active.due_today.count
        end

        def members_with_overdue_books
          overdue_borrowings = Borrowing.active.overdue.includes(:user, :book)

          overdue_borrowings.group_by(&:user).map do |user, borrowings|
            {
              id: user.id,
              email: user.email,
              overdue_books: borrowings.map do |borrowing|
                {
                  id: borrowing.book.id,
                  title: borrowing.book.title,
                  author: borrowing.book.author,
                  due_date: borrowing.due_date,
                  days_overdue: (Date.current - borrowing.due_date.to_date).to_i
                }
              end
            }
          end
        end
      end
    end
  end
end
