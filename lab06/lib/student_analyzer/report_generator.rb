require_relative 'statistics'

module StudentAnalyzer
  class ReportGenerator
    def initialize(grades)
      @grades = grades
      @statistics = Statistics.new(grades)
    end

    def generate
      lines = ['ЗВІТ УСПІШНОСТІ СТУДЕНТІВ', '', 'Оцінки студентів:']

      if @grades.empty?
        lines << 'Даних про оцінки немає.'
      else
        @grades.each do |record|
          lines << "#{record.name} | #{record.subject} | #{record.grade}"
        end
      end

      lines.concat(['', 'Середній бал студентів:'])
      append_averages(lines, @statistics.student_averages)
      lines.concat(['', 'Найвищий середній бал:'])
      append_averages(lines, @statistics.highest_students)
      lines.concat(['', 'Найнижчий середній бал:'])
      append_averages(lines, @statistics.lowest_students)
      lines.concat(['', 'Середній бал за предметами:'])
      append_averages(lines, @statistics.subject_averages)
      lines.join("\n") + "\n"
    end

    private

    def append_averages(lines, averages)
      if averages.empty?
        lines << 'Даних немає.'
      else
        averages.each { |name, value| lines << "#{name}: #{format('%.2f', value)}" }
      end
    end
  end
end
