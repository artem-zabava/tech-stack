require_relative 'grade'
require_relative 'store'
require_relative 'statistics'
require_relative 'report_generator'

module StudentAnalyzer
  class Application
    DEFAULT_REPORT_PATH = File.expand_path('../../report.txt', __dir__).freeze

    def initialize(input: $stdin, output: $stdout, data_path: Store::DEFAULT_PATH, report_path: DEFAULT_REPORT_PATH)
      @input = input
      @output = output
      @store = Store.new(path: data_path)
      @report_path = report_path
    end

    def run
      loop do
        show_menu
        command = @input.gets
        unless command
          @output.puts 'Роботу завершено.'
          break
        end

        begin
          case command.strip
          when '1' then show_grades
          when '2' then show_student_averages
          when '3' then show_extremes
          when '4' then show_subject_averages
          when '5' then search_student
          when '6' then save_report
          when '7' then add_grade
          when '8' then edit_grade
          when '9' then delete_grade
          when '0'
            @output.puts 'Роботу завершено.'
            break
          else
            @output.puts 'Невідома команда. Виберіть пункт від 0 до 9.'
          end
        rescue ValidationError, DataError, SaveError, SystemCallError, IOError => error
          @output.puts "Помилка: #{error.message}"
        end
      end
    end

    private

    def show_menu
      @output.puts
      @output.puts '=== Аналіз успішності студентів ==='
      @output.puts '1. Показати всі оцінки'
      @output.puts '2. Середній бал студентів'
      @output.puts '3. Найвищий і найнижчий середній бал'
      @output.puts '4. Середній бал за предметами'
      @output.puts '5. Пошук студента за ім’ям'
      @output.puts '6. Створити report.txt'
      @output.puts '7. Додати оцінку'
      @output.puts '8. Редагувати оцінку'
      @output.puts '9. Видалити оцінку'
      @output.puts '0. Вихід'
      @output.print 'Ваш вибір: '
    end

    def show_grades
      records = @store.grades
      return show_empty_message if records.empty?

      @output.puts '№ | Студент | Предмет | Оцінка'
      records.each_with_index do |record, index|
        @output.puts "#{index + 1} | #{record.name} | #{record.subject} | #{record.grade}"
      end
      true
    end

    def show_student_averages
      show_averages('Середній бал студентів', Statistics.new(@store.grades).student_averages)
    end

    def show_extremes
      statistics = Statistics.new(@store.grades)
      highest = statistics.highest_students
      lowest = statistics.lowest_students
      if highest.empty?
        show_empty_message
        return
      end

      @output.puts 'Найвищий середній бал:'
      print_averages(highest)
      @output.puts 'Найнижчий середній бал:'
      print_averages(lowest)
    end

    def show_subject_averages
      show_averages('Середній бал за предметами', Statistics.new(@store.grades).subject_averages)
    end

    def search_student
      name = read_value('Ім’я для пошуку: ')
      return unless name

      query = name.strip
      raise ValidationError, 'Ім’я для пошуку не може бути порожнім.' if query.empty?

      matches = @store.grades.select { |record| record.name.downcase == query.downcase }
      if matches.empty?
        @output.puts "Студента «#{query}» не знайдено."
      else
        @output.puts "Оцінки студента «#{query}»:"
        matches.each { |record| @output.puts "#{record.subject}: #{record.grade}" }
      end
    end

    def save_report
      contents = ReportGenerator.new(@store.grades).generate
      File.write(@report_path, contents, mode: 'w', encoding: 'UTF-8')
      @output.puts "Звіт збережено у файлі #{@report_path}."
    end

    def add_grade
      name = read_value('Ім’я студента: ')
      subject = read_value('Предмет: ')
      grade = read_value('Оцінка (0–100): ')
      return unless name && subject && grade

      record = @store.add(name: name, subject: subject, grade: grade)
      @output.puts "Додано: #{record.name}, #{record.subject}, #{record.grade}."
    end

    def edit_grade
      return unless show_grades

      index = read_value('Номер оцінки для редагування: ')
      return unless index

      name = read_value('Нове ім’я студента: ')
      subject = read_value('Новий предмет: ')
      grade = read_value('Нова оцінка (0–100): ')
      return unless name && subject && grade

      record = @store.update(index: index, name: name, subject: subject, grade: grade)
      @output.puts "Оцінку оновлено: #{record.name}, #{record.subject}, #{record.grade}."
    end

    def delete_grade
      return unless show_grades

      index = read_value('Номер оцінки для видалення: ')
      return unless index

      @store.delete(index: index)
      @output.puts 'Оцінку видалено.'
    end

    def show_averages(title, averages)
      if averages.empty?
        show_empty_message
        return
      end

      @output.puts "#{title}:"
      print_averages(averages)
    end

    def print_averages(averages)
      averages.each { |name, value| @output.puts "#{name}: #{format('%.2f', value)}" }
    end

    def show_empty_message
      @output.puts 'Даних про оцінки немає.'
      false
    end

    def read_value(prompt)
      @output.print prompt
      @input.gets&.chomp
    end
  end
end
