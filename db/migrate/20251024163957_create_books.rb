class CreateBooks < ActiveRecord::Migration[8.1]
  def change
    create_table :books do |t|
      t.string :title, null: false, limit: 255
      t.string :author, null: false, limit: 100
      t.string :genre, limit: 50
      t.string :isbn, null: false, limit: 17
      t.integer :total_copies, null: false, default: 1

      t.timestamps
    end

    add_index :books, :isbn, unique: true
    add_index :books, :title
    add_index :books, :author
    add_index :books, :genre
  end
end
