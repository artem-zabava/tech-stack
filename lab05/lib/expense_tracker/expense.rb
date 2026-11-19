require 'date'

module ExpenseTracker
  CATEGORIES = %w[food transport study entertainment other].freeze

  class ValidationError < StandardError
  end

  class Expense
    FIELDS = %w[id date amount_in_kopecks category description].freeze

    attr_reader :id, :date, :amount_in_kopecks, :category, :description

    def initialize(id:, date:, amount_in_kopecks:, category:, description:)
      raise ValidationError, 'Ідентифікатор має бути додатним цілим числом.' unless id.is_a?(Integer) && id.positive?
      raise ValidationError, 'Дата має бути реальною датою у форматі YYYY-MM-DD.' unless valid_date?(date)
      unless amount_in_kopecks.is_a?(Integer) && amount_in_kopecks.positive?
        raise ValidationError, 'Сума має бути додатним цілим числом копійок.'
      end
      unless CATEGORIES.include?(category)
        raise ValidationError, "Категорія має бути однією з: #{CATEGORIES.join(', ')}."
      end

      normalized_description = description.is_a?(String) ? description.strip : ''
      if normalized_description.empty? || normalized_description.length > 200
        raise ValidationError, 'Опис має містити від 1 до 200 символів після видалення крайніх пробілів.'
      end

      @id = id
      @date = date.dup.freeze
      @amount_in_kopecks = amount_in_kopecks
      @category = category.dup.freeze
      @description = normalized_description.freeze
      freeze
    end

    def self.from_hash(data)
      raise ValidationError, 'Запис витрати має бути JSON-об’єктом.' unless data.is_a?(Hash)
      unless data.keys.sort == FIELDS.sort
        raise ValidationError, "Запис має містити поля: #{FIELDS.join(', ')}."
      end

      new(
        id: data['id'],
        date: data['date'],
        amount_in_kopecks: data['amount_in_kopecks'],
        category: data['category'],
        description: data['description']
      )
    end

    def with_id(new_id)
      self.class.new(
        id: new_id,
        date: date,
        amount_in_kopecks: amount_in_kopecks,
        category: category,
        description: description
      )
    end

    def to_h
      {
        'id' => id,
        'date' => date,
        'amount_in_kopecks' => amount_in_kopecks,
        'category' => category,
        'description' => description
      }
    end

    private

    def valid_date?(value)
      value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/) &&
        Date.iso8601(value).then { |date| date.year.positive? && date.iso8601 == value }
    rescue Date::Error
      false
    end
  end
end
