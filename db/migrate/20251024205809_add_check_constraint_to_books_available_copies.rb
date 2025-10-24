class AddCheckConstraintToBooksAvailableCopies < ActiveRecord::Migration[8.1]
  def change
    # Add a check constraint to ensure total_copies cannot go below 0
    # This provides database-level protection against race conditions
    add_check_constraint :books, "total_copies >= 0", name: "books_total_copies_check"
  end
end
