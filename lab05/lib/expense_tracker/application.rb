require_relative 'expense'
require_relative 'store'

module ExpenseTracker
  class Application
    def initialize(input: STDIN, output: $stdout, store: Store.new)
      @input = input
      @output = output
      @store = store
    end

    def run
      loop do
        show_menu
        choice = @input.gets
        unless choice
          @output.puts "\nРоботу програми завершено."
          return
        end

        case choice.strip
        when '1' then add_expense
        when '2' then show_expenses(@store.expenses)
        when '3' then filter_expenses
        when '4' then delete_expense
        when '5' then show_statistics
        when '6' then import_expenses
        when '7'
          @output.puts 'До побачення!'
          return
        else
          @output.puts 'Помилка: оберіть пункт від 1 до 7.'
        end
      end
    end

    private

    def show_menu
      @output.puts "\n=== ExpenseTracker ==="
      @output.puts '1. Додати витрату'
      @output.puts '2. Переглянути всі витрати'
      @output.puts '3. Фільтрувати за категорією та періодом'
      @output.puts '4. Видалити витрату'
      @output.puts '5. Переглянути статистику'
      @output.puts '6. Імпортувати витрати з JSON'
      @output.puts '7. Завершити роботу'
      @output.print 'Ваш вибір: '
    end

    def add_expense
      date = read_value('Дата (YYYY-MM-DD): ')
      return unless date

      amount_text = read_value('Сума у копійках (ціле додатне число): ')
      return unless amount_text
      amount_text = amount_text.strip
      unless amount_text.match?(/\A\d+\z/) && amount_text.to_i.positive?
        @output.puts 'Помилка: сума має бути додатним цілим числом копійок.'
        return
      end

      category = read_value("Категорія (#{CATEGORIES.join(', ')}): ")
      return unless category
      category = category.strip.downcase

      description = read_value('Опис (до 200 символів): ')
      return unless description

      expense = @store.add(
        date: date.strip,
        amount_in_kopecks: amount_text.to_i,
        category: category,
        description: description
      )
      @output.puts "Витрату №#{expense.id} додано й збережено."
    rescue ValidationError, SaveError => error
      @output.puts "Помилка: #{error.message}"
    end

    def filter_expenses
      category_text = read_value("Категорія (#{CATEGORIES.join(', ')}): ")
      return unless category_text

      category = category_text.strip.downcase
      unless CATEGORIES.include?(category)
        @output.puts "Помилка: доступні категорії: #{CATEGORIES.join(', ')}."
        return
      end

      start_date_text = read_value('Початок періоду (YYYY-MM-DD): ')
      return unless start_date_text
      end_date_text = read_value('Кінець періоду (YYYY-MM-DD): ')
      return unless end_date_text

      start_date = normalize_date(start_date_text, 'початку')
      return unless start_date
      end_date = normalize_date(end_date_text, 'кінця')
      return unless end_date

      if start_date > end_date
        @output.puts 'Помилка: початок періоду не може бути пізніше за його кінець.'
        return
      end

      filtered = @store.expenses.select do |expense|
        expense.category == category && expense.date >= start_date && expense.date <= end_date
      end
      show_expenses(filtered)
    end

    def delete_expense
      id_text = read_value('Ідентифікатор витрати: ')
      return unless id_text
      unless id_text.strip.match?(/\A\d+\z/) && id_text.to_i.positive?
        @output.puts 'Помилка: введіть додатний цілий ідентифікатор.'
        return
      end

      id = id_text.to_i
      expense = @store.find(id)
      unless expense
        @output.puts "Витрату з ідентифікатором #{id} не знайдено."
        return
      end

      @output.puts "Буде видалено: №#{expense.id}, #{expense.date}, #{format_amount(expense.amount_in_kopecks)} грн, " \
                   "#{expense.category}, #{expense.description}"
      confirmation = read_value('Підтвердити видалення? (так/ні): ')
      return unless confirmation

      case confirmation.strip.downcase
      when 'так'
        if @store.delete(id)
          @output.puts "Витрату №#{id} видалено й збережено."
        end
      when 'ні'
        @output.puts 'Видалення скасовано.'
      else
        @output.puts 'Помилка: введіть так для підтвердження або ні для скасування.'
      end
    rescue SaveError => error
      @output.puts "Помилка: #{error.message}"
    end

    def show_statistics
      expenses = @store.expenses
      total = expenses.sum(&:amount_in_kopecks)
      @output.puts "\nКількість витрат: #{expenses.length}"
      @output.puts "Загальна сума: #{format_amount(total)} грн"

      @output.puts "\nЗа категоріями:"
      CATEGORIES.each do |category|
        matching = expenses.select { |expense| expense.category == category }
        amount = matching.sum(&:amount_in_kopecks)
        @output.puts "#{category}: #{matching.length} витрат, #{format_amount(amount)} грн"
      end
    end

    def import_expenses
      path = read_value('Шлях до JSON-файла: ')
      return unless path
      raise ImportError, 'Вкажіть шлях до JSON-файла.' if path.strip.empty?

      result = @store.import(path.strip)
      if result[:count].zero?
        @output.puts 'JSON-файл не містить витрат; дані не змінено.'
      else
        @output.puts "Імпортовано й збережено записів: #{result[:count]}."
        if result[:remapped_count].positive?
          @output.puts "Конфліктні ідентифікатори замінено: #{result[:remapped_count]}."
        end
      end
    rescue ImportError, SaveError => error
      @output.puts "Помилка імпорту: #{error.message}"
    end

    def show_expenses(expenses)
      if expenses.empty?
        @output.puts 'Витрат не знайдено.'
        return
      end

      rows = expenses.sort_by(&:id).map do |expense|
        [expense.id.to_s, expense.date, "#{format_amount(expense.amount_in_kopecks)} грн", expense.category,
         expense.description]
      end
      headers = %w[ID Дата Сума Категорія Опис]
      widths = headers.each_index.map do |index|
        ([headers[index]] + rows.map { |row| row[index] }).map(&:length).max
      end
      separator = '+' + widths.map { |width| '-' * (width + 2) }.join('+') + '+'

      @output.puts separator
      @output.puts '|' + headers.each_with_index.map { |value, index| " #{value.ljust(widths[index])} " }.join('|') + '|'
      @output.puts separator
      rows.each do |row|
        @output.puts '|' + row.each_with_index.map { |value, index| " #{value.ljust(widths[index])} " }.join('|') + '|'
      end
      @output.puts separator
    end

    def normalize_date(value, boundary)
      Expense.new(
        id: 1,
        date: value.strip,
        amount_in_kopecks: 1,
        category: CATEGORIES.first,
        description: 'Перевірка'
      ).date
    rescue ValidationError
      @output.puts "Помилка: введіть реальну дату #{boundary} періоду у форматі YYYY-MM-DD."
      nil
    end

    def read_value(prompt)
      @output.print prompt
      @input.gets
    end

    def format_amount(amount_in_kopecks)
      "#{amount_in_kopecks / 100}.#{format('%02d', amount_in_kopecks % 100)}"
    end
  end
end
