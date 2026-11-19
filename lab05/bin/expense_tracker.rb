require_relative '../lib/expense_tracker/application'

begin
  ExpenseTracker::Application.new.run
rescue ExpenseTracker::DataError => error
  warn "Помилка завантаження даних: #{error.message}"
  exit 1
end
