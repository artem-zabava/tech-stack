require 'fileutils'
require 'json'
require 'set'
require 'tempfile'
require_relative 'expense'

module ExpenseTracker
  class DataError < StandardError
  end

  class ImportError < StandardError
  end

  class SaveError < StandardError
  end

  class Store
    DEFAULT_PATH = File.expand_path('../../data/expenses.json', __dir__).freeze

    def initialize(path: DEFAULT_PATH)
      @path = File.expand_path(path)
      @expenses = load_expenses
    end

    def expenses
      @expenses.dup
    end

    def add(date:, amount_in_kopecks:, category:, description:)
      expense = Expense.new(
        id: next_id,
        date: date,
        amount_in_kopecks: amount_in_kopecks,
        category: category,
        description: description
      )
      persist(@expenses + [expense])
      expense
    end

    def find(id)
      @expenses.find { |expense| expense.id == id }
    end

    def delete(id)
      expense = find(id)
      return false unless expense

      persist(@expenses.reject { |item| item.id == id })
      true
    end

    def import(path)
      records = JSON.parse(File.read(path))
      raise ImportError, 'JSON-файл має містити масив витрат.' unless records.is_a?(Array)

      imported = records.each_with_index.map do |record, index|
        Expense.from_hash(record)
      rescue ValidationError => error
        raise ImportError, "Запис №#{index + 1}: #{error.message}"
      end

      occupied_ids = @expenses.map(&:id).to_set
      next_id = (occupied_ids.max || 0) + 1
      remapped_count = 0
      merged = @expenses.dup

      imported.each do |expense|
        if occupied_ids.include?(expense.id)
          next_id += 1 while occupied_ids.include?(next_id)
          expense = expense.with_id(next_id)
          next_id += 1
          remapped_count += 1
        end
        occupied_ids.add(expense.id)
        merged << expense
      end

      persist(merged) unless imported.empty?
      @expenses = merged unless imported.empty?
      { count: imported.length, remapped_count: remapped_count }
    rescue JSON::ParserError => error
      raise ImportError, "Некоректний JSON: #{error.message}"
    rescue SystemCallError, IOError => error
      raise ImportError, "Не вдалося прочитати файл: #{error.message}"
    end

    private

    def next_id
      (@expenses.map(&:id).max || 0) + 1
    end

    def load_expenses
      return [] unless File.exist?(@path)

      contents = File.read(@path)
      raise DataError, 'Файл даних порожній.' if contents.strip.empty?

      records = JSON.parse(contents)
      raise DataError, 'Кореневе значення JSON має бути масивом витрат.' unless records.is_a?(Array)

      expenses = records.map { |record| Expense.from_hash(record) }
      ids = expenses.map(&:id)
      raise DataError, 'Файл містить повторювані ідентифікатори.' unless ids.uniq.length == ids.length

      expenses
    rescue JSON::ParserError => error
      raise DataError, "Файл містить пошкоджений JSON: #{error.message}"
    rescue ValidationError => error
      raise DataError, "Файл містить некоректний запис: #{error.message}"
    rescue SystemCallError, IOError => error
      raise DataError, "Не вдалося прочитати файл даних: #{error.message}"
    end

    def persist(expenses)
      directory = File.dirname(@path)
      FileUtils.mkdir_p(directory)
      contents = JSON.pretty_generate(expenses.map(&:to_h))

      Tempfile.create(['expenses', '.json'], directory) do |file|
        file.write(contents)
        file.flush
        file.fsync
        File.rename(file.path, @path)
      end
      @expenses = expenses
    rescue SystemCallError, IOError, JSON::GeneratorError => error
      raise SaveError, "Не вдалося зберегти зміни: #{error.message}"
    end
  end
end
