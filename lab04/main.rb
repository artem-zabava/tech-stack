require_relative 'game'

module Battleship
  class Menu
    def initialize(input: STDIN, output: $stdout)
      @input = input
      @output = output
      @wins = 0
      @losses = 0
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
        when '1' then start_game
        when '2' then show_rules
        when '3'
          @output.puts "Статистика за сеанс: перемог — #{@wins}, поразок — #{@losses}."
          @output.puts 'До побачення!'
          return
        else
          @output.puts 'Помилка: оберіть пункт 1, 2 або 3.'
        end
      end
    end

    private

    def show_menu
      @output.puts "\n=== Морський бій ==="
      @output.puts "Статистика за сеанс: перемог — #{@wins}, поразок — #{@losses}"
      @output.puts '1. Нова гра'
      @output.puts '2. Правила'
      @output.puts '3. Вихід'
      @output.print 'Ваш вибір: '
    end

    def start_game
      result = Game.new(input: @input, output: @output).play
      @wins += 1 if result == :win
      @losses += 1 if result == :loss
    end

    def show_rules
      @output.puts <<~RULES
        Правила:
        - Поле має розмір 10×10; рядки позначені літерами A–J, стовпці — числами 1–10.
        - Флот складається з 1 корабля на 4 клітинки, 2 на 3, 3 на 2 та 4 на 1.
        - Кораблі розміщуються випадково й не торкаються один одного, навіть по діагоналі.
        - Гравці стріляють по черзі. Повторний постріл відхиляється.
        - Щоб завершити поточну гру, введіть q; цей вихід не зараховується як поразка.
      RULES
    end
  end
end

Battleship::Menu.new.run if $PROGRAM_NAME == __FILE__
