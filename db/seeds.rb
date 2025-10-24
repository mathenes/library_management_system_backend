# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

puts "Creating seed data..."

# Clear existing books
Book.destroy_all

# Sample data for books
books_data = [
  { title: "The Great Gatsby", author: "F. Scott Fitzgerald", genre: "Fiction", isbn: "9780743273565", total_copies: 5 },
  { title: "To Kill a Mockingbird", author: "Harper Lee", genre: "Fiction", isbn: "9780061120084", total_copies: 4 },
  { title: "1984", author: "George Orwell", genre: "Science Fiction", isbn: "9780451524935", total_copies: 6 },
  { title: "Pride and Prejudice", author: "Jane Austen", genre: "Romance", isbn: "9780141439518", total_copies: 3 },
  { title: "The Catcher in the Rye", author: "J.D. Salinger", genre: "Fiction", isbn: "9780316769174", total_copies: 4 },
  { title: "Harry Potter and the Sorcerer's Stone", author: "J.K. Rowling", genre: "Fantasy", isbn: "9780590353427", total_copies: 8 },
  { title: "The Hobbit", author: "J.R.R. Tolkien", genre: "Fantasy", isbn: "9780547928227", total_copies: 5 },
  { title: "Fahrenheit 451", author: "Ray Bradbury", genre: "Science Fiction", isbn: "9781451673319", total_copies: 4 },
  { title: "Jane Eyre", author: "Charlotte Brontë", genre: "Romance", isbn: "9780141441146", total_copies: 3 },
  { title: "The Lord of the Rings", author: "J.R.R. Tolkien", genre: "Fantasy", isbn: "9780544003415", total_copies: 7 },
  { title: "Animal Farm", author: "George Orwell", genre: "Fiction", isbn: "9780451526342", total_copies: 5 },
  { title: "Brave New World", author: "Aldous Huxley", genre: "Science Fiction", isbn: "9780060850524", total_copies: 4 },
  { title: "The Chronicles of Narnia", author: "C.S. Lewis", genre: "Fantasy", isbn: "9780066238500", total_copies: 6 },
  { title: "Wuthering Heights", author: "Emily Brontë", genre: "Romance", isbn: "9780141439556", total_copies: 3 },
  { title: "The Alchemist", author: "Paulo Coelho", genre: "Fiction", isbn: "9780062315007", total_copies: 5 },
  { title: "Moby-Dick", author: "Herman Melville", genre: "Adventure", isbn: "9781503280786", total_copies: 3 },
  { title: "War and Peace", author: "Leo Tolstoy", genre: "Historical Fiction", isbn: "9781400079988", total_copies: 2 },
  { title: "The Odyssey", author: "Homer", genre: "Epic", isbn: "9780140268867", total_copies: 4 },
  { title: "Crime and Punishment", author: "Fyodor Dostoevsky", genre: "Psychological Fiction", isbn: "9780486415871", total_copies: 3 },
  { title: "The Brothers Karamazov", author: "Fyodor Dostoevsky", genre: "Philosophical Fiction", isbn: "9780374528379", total_copies: 2 },
  { title: "Don Quixote", author: "Miguel de Cervantes", genre: "Adventure", isbn: "9780060934347", total_copies: 3 },
  { title: "The Divine Comedy", author: "Dante Alighieri", genre: "Epic", isbn: "9780142437223", total_copies: 2 },
  { title: "One Hundred Years of Solitude", author: "Gabriel García Márquez", genre: "Magical Realism", isbn: "9780060883287", total_copies: 4 },
  { title: "The Count of Monte Cristo", author: "Alexandre Dumas", genre: "Adventure", isbn: "9780140449266", total_copies: 3 },
  { title: "Great Expectations", author: "Charles Dickens", genre: "Fiction", isbn: "9780141439563", total_copies: 4 },
  { title: "A Tale of Two Cities", author: "Charles Dickens", genre: "Historical Fiction", isbn: "9780486406510", total_copies: 3 },
  { title: "The Picture of Dorian Gray", author: "Oscar Wilde", genre: "Gothic Fiction", isbn: "9780141439570", total_copies: 3 },
  { title: "Frankenstein", author: "Mary Shelley", genre: "Gothic Fiction", isbn: "9780486282114", total_copies: 4 },
  { title: "Dracula", author: "Bram Stoker", genre: "Horror", isbn: "9780486411095", total_copies: 4 },
  { title: "The Grapes of Wrath", author: "John Steinbeck", genre: "Fiction", isbn: "9780143039433", total_copies: 3 },
  { title: "Of Mice and Men", author: "John Steinbeck", genre: "Fiction", isbn: "9780140177398", total_copies: 5 },
  { title: "The Old Man and the Sea", author: "Ernest Hemingway", genre: "Fiction", isbn: "9780684801223", total_copies: 4 },
  { title: "For Whom the Bell Tolls", author: "Ernest Hemingway", genre: "War Fiction", isbn: "9780684803357", total_copies: 3 },
  { title: "The Sun Also Rises", author: "Ernest Hemingway", genre: "Fiction", isbn: "9780743297332", total_copies: 3 },
  { title: "Catch-22", author: "Joseph Heller", genre: "Satire", isbn: "9781451626650", total_copies: 4 },
  { title: "Slaughterhouse-Five", author: "Kurt Vonnegut", genre: "Science Fiction", isbn: "9780385333849", total_copies: 4 },
  { title: "The Handmaid's Tale", author: "Margaret Atwood", genre: "Dystopian Fiction", isbn: "9780385490818", total_copies: 5 },
  { title: "The Road", author: "Cormac McCarthy", genre: "Post-apocalyptic Fiction", isbn: "9780307387899", total_copies: 4 },
  { title: "Life of Pi", author: "Yann Martel", genre: "Adventure", isbn: "9780156027328", total_copies: 4 },
  { title: "The Kite Runner", author: "Khaled Hosseini", genre: "Historical Fiction", isbn: "9781594631931", total_copies: 5 },
  { title: "The Book Thief", author: "Markus Zusak", genre: "Historical Fiction", isbn: "9780375842207", total_copies: 5 },
  { title: "The Hunger Games", author: "Suzanne Collins", genre: "Dystopian Fiction", isbn: "9780439023481", total_copies: 6 },
  { title: "Divergent", author: "Veronica Roth", genre: "Dystopian Fiction", isbn: "9780062024039", total_copies: 5 },
  { title: "The Fault in Our Stars", author: "John Green", genre: "Young Adult Fiction", isbn: "9780525478812", total_copies: 6 },
  { title: "Gone Girl", author: "Gillian Flynn", genre: "Thriller", isbn: "9780307588371", total_copies: 5 },
  { title: "The Girl with the Dragon Tattoo", author: "Stieg Larsson", genre: "Mystery", isbn: "9780307454546", total_copies: 5 },
  { title: "The Da Vinci Code", author: "Dan Brown", genre: "Mystery", isbn: "9780307474278", total_copies: 6 },
  { title: "Angels & Demons", author: "Dan Brown", genre: "Mystery", isbn: "9780743275972", total_copies: 4 },
  { title: "The Shining", author: "Stephen King", genre: "Horror", isbn: "9780307743657", total_copies: 5 },
  { title: "It", author: "Stephen King", genre: "Horror", isbn: "9781501142970", total_copies: 5 }
]

puts "Creating #{books_data.length} books..."
books_data.each do |book_attrs|
  Book.create!(book_attrs)
end

puts "Seed data created successfully!"
puts "Total books: #{Book.count}"
