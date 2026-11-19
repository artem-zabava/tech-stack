require 'csv'
require 'fileutils'
require 'tempfile'
require_relative 'grade'

module StudentAnalyzer
  class DataError < StandardError
  end

  class SaveError < StandardError
  end

  class Store
    DEFAULT_PATH = File.expand_path('../../data/students.csv', __dir__).freeze

    def initialize(path: DEFAULT_PATH)
      @path = File.expand_path(path)
      @grades = load_grades
    end

    def grades
      @grades.dup
    end

    def add(name:, subject:, grade:)
      record = Grade.new(name: name, subject: subject, grade: grade)
      persist(@grades + [record])
      record
    end

    def update(index:, name:, subject:, grade:)
      position = record_position(index)
      replacement = Grade.new(name: name, subject: subject, grade: grade)
      updated = @grades.dup
      updated[position] = replacement
      persist(updated)
      replacement
    end

    def delete(index:)
      position = record_position(index)
      persist(@grades.each_with_index.reject { |_record, item_index| item_index == position }.map(&:first))
    end

    private

    def record_position(index)
      number = Integer(index.to_s, 10)
      unless number.between?(1, @grades.length)
        raise ValidationError, "Номер оцінки має бути від 1 до #{@grades.length}."
      end

      number - 1
    rescue ArgumentError, TypeError
      raise ValidationError, 'Номер оцінки має бути цілим числом.'
    end

    def load_grades
      return [] unless File.exist?(@path)

      contents = File.read(@path, encoding: 'UTF-8')
      raise DataError, 'CSV-файл порожній.' if contents.strip.empty?

      table = CSV.parse(contents, headers: true)
      unless table.headers == Grade::FIELDS
        raise DataError, "Заголовок CSV має бути: #{Grade::FIELDS.join(',')}"
      end

      table.each_with_index.map do |row, index|
        unless row.fields.length == Grade::FIELDS.length
          raise DataError, "Запис у рядку #{index + 2} має містити рівно три поля."
        end

        Grade.new(name: row['name'], subject: row['subject'], grade: row['grade'])
      rescue ValidationError => error
        raise DataError, "Некоректні дані в рядку #{index + 2}: #{error.message}"
      end
    rescue CSV::MalformedCSVError => error
      raise DataError, "CSV-файл має некоректний формат: #{error.message}"
    rescue SystemCallError, IOError => error
      raise DataError, "Не вдалося прочитати CSV-файл: #{error.message}"
    end

    def persist(grades)
      FileUtils.mkdir_p(File.dirname(@path))
      contents = CSV.generate do |csv|
        csv << Grade::FIELDS
        grades.each { |record| csv << record.to_csv_row }
      end

      Tempfile.create(['students', '.csv'], File.dirname(@path)) do |file|
        file.write(contents)
        file.flush
        file.fsync
        File.rename(file.path, @path)
      end
      @grades = grades
    rescue SystemCallError, IOError => error
      raise SaveError, "Не вдалося зберегти CSV-файл: #{error.message}"
    end
  end
end
