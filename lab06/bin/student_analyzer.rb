require_relative '../lib/student_analyzer/application'

begin
  StudentAnalyzer::Application.new.run
rescue StudentAnalyzer::DataError => error
  warn "Помилка даних: #{error.message}"
  exit 1
rescue SystemCallError, IOError => error
  warn "Помилка введення-виведення: #{error.message}"
  exit 1
end
