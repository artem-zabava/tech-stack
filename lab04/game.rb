require_relative 'board'
require_relative 'errors'
require_relative 'player'

module Battleship
  class Game
    def initialize(input: STDIN, output: $stdout, random: Random.new)
      @input = input
      @output = output
      @random = random
      @player_board = Board.new(random: @random)
      @computer_board = Board.new(random: @random)
      @computer = ComputerPlayer.new('Комп’ютер', random: @random)
    end

    def play
      loop do
        display_boards
        shot = read_player_shot
        return :quit unless shot

        coordinate, result = shot
        @output.puts "Ваш постріл у #{coordinate_label(coordinate)}: #{result_message(result)}"
        return finish(:win) if @computer_board.all_ships_sunk?

        computer_coordinate, computer_result = @computer.shoot(@player_board)
        @output.puts "Постріл комп’ютера у #{coordinate_label(computer_coordinate)}: " \
                     "#{result_message(computer_result)}"
        return finish(:loss) if @player_board.all_ships_sunk?
      end
    end

    private

    def display_boards(reveal_opponent: false)
      @output.puts "\nВаше поле (S — корабель, X — влучання, o — промах):"
      @output.puts @player_board.render(reveal_ships: true)
      @output.puts "\nПоле комп’ютера (. — невідома клітинка):"
      @output.puts @computer_board.render(reveal_ships: reveal_opponent)
    end

    def read_player_shot
      loop do
        @output.print 'Введіть координату пострілу (A1–J10) або q для виходу: '
        input = @input.gets
        return nil unless input
        return nil if input.strip.casecmp('q').zero?

        begin
          coordinate = parse_coordinate(input)
          return [coordinate, @computer_board.shoot(coordinate)]
        rescue InvalidCoordinateError, AlreadyShotError => error
          @output.puts "Помилка: #{error.message}"
        end
      end
    end

    def parse_coordinate(input)
      match = input.strip.match(/\A([A-J])\s*(10|[1-9])\z/i)
      unless match
        raise InvalidCoordinateError, 'Введіть рядок A–J і стовпець 1–10, наприклад B7.'
      end

      [match[1].upcase.ord - 'A'.ord, match[2].to_i - 1]
    end

    def coordinate_label(coordinate)
      "#{(65 + coordinate[0]).chr}#{coordinate[1] + 1}"
    end

    def result_message(result)
      case result
      when :miss then 'промах.'
      when :hit then 'влучання!'
      when :sunk then 'знищив корабель!'
      else raise ArgumentError, "Невідомий результат пострілу: #{result}"
      end
    end

    def finish(result)
      display_boards(reveal_opponent: true)
      @output.puts(result == :win ? 'Ви перемогли!' : 'Комп’ютер переміг.')
      result
    end
  end
end
