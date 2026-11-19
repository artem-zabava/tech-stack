module StudentAnalyzer
  class Statistics
    def initialize(grades)
      @grades = grades
    end

    def student_averages
      averages_for(:name)
    end

    def subject_averages
      averages_for(:subject)
    end

    def highest_students
      extremes(student_averages, :max)
    end

    def lowest_students
      extremes(student_averages, :min)
    end

    private

    def averages_for(attribute)
      @grades.group_by { |record| record.public_send(attribute) }
             .transform_values { |records| average(records) }
    end

    def average(records)
      (records.sum(&:grade).to_f / records.length).round(2)
    end

    def extremes(averages, direction)
      return {} if averages.empty?

      target = averages.values.public_send(direction)
      averages.select { |_name, value| value == target }
    end
  end
end
