require 'set'

module Battleship
  class Player
    attr_reader :name

    def initialize(name)
      @name = name
    end
  end

  class ComputerPlayer < Player
    def initialize(name, random: Random.new)
      super(name)
      @random = random
      @fired_coordinates = Set.new
    end

    def shoot(board)
      available = []
      Board::SIZE.times do |row|
        Board::SIZE.times do |column|
          coordinate = [row, column]
          available << coordinate unless @fired_coordinates.include?(coordinate)
        end
      end

      coordinate = available.sample(random: @random)
      @fired_coordinates.add(coordinate)
      [coordinate, board.shoot(coordinate)]
    end
  end
end
