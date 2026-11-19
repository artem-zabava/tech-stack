module StudentAnalyzer
  class ValidationError < StandardError
  end

  class Grade
    FIELDS = %w[name subject grade].freeze

    attr_reader :name, :subject, :grade

    def initialize(name:, subject:, grade:)
      @name = name.to_s.strip
      @subject = subject.to_s.strip
      raise ValidationError, 'Ім’я студента не може бути порожнім.' if @name.empty?
      raise ValidationError, 'Назва предмета не може бути порожньою.' if @subject.empty?

      @grade = Integer(grade.to_s, 10)
      raise ValidationError, 'Оцінка має бути цілим числом від 0 до 100.' unless @grade.between?(0, 100)
    rescue ArgumentError, TypeError
      raise ValidationError, 'Оцінка має бути цілим числом від 0 до 100.'
    end

    def to_csv_row
      [name, subject, grade]
    end
  end
end
