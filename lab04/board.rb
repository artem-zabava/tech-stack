require 'set'
require_relative 'errors'
require_relative 'ship'

module Battleship
  class Board
    SIZE = 10
    FLEET = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1].freeze

    attr_reader :ships

    def initialize(random: Random.new)
      @random = random
      @shots = Set.new
      place_fleet
    end

    def shoot(coordinate)
      unless valid_coordinate?(coordinate)
        raise InvalidCoordinateError, 'Координата має бути в межах поля 10×10.'
      end
      if @shots.include?(coordinate)
        raise AlreadyShotError, 'У цю клітинку вже стріляли.'
      end

      @shots.add(coordinate)
      ship = @ships.find { |candidate| candidate.occupies?(coordinate) }
      return :miss unless ship

      ship.hit(coordinate)
      ship.sunk? ? :sunk : :hit
    end

    def all_ships_sunk?
      @ships.all?(&:sunk?)
    end

    def render(reveal_ships: false)
      lines = ['    ' + (1..SIZE).map { |column| format('%2d', column) }.join(' ')]
      lines << '   +' + ('---+' * SIZE)

      SIZE.times do |row|
        cells = SIZE.times.map do |column|
          coordinate = [row, column]
          cell_marker(coordinate, reveal_ships)
        end
        lines << " #{(65 + row).chr} |" + cells.map { |marker| format(' %s |', marker) }.join
        lines << '   +' + ('---+' * SIZE)
      end

      lines.join("\n")
    end

    private

    def valid_coordinate?(coordinate)
      coordinate.is_a?(Array) && coordinate.length == 2 &&
        coordinate.all? { |value| value.is_a?(Integer) && value.between?(0, SIZE - 1) }
    end

    def cell_marker(coordinate, reveal_ships)
      ship = @ships.find { |candidate| candidate.occupies?(coordinate) }
      if @shots.include?(coordinate)
        ship ? 'X' : 'o'
      elsif ship && reveal_ships
        'S'
      else
        '.'
      end
    end

    def place_fleet
      placements = []
      unless place_ship_at(0, Set.new, placements)
        raise StandardError, 'Не вдалося розмістити флот на ігровому полі.'
      end

      @ships = placements
    end

    def place_ship_at(index, blocked, placements)
      return true if index == FLEET.length

      ship_size = FLEET[index]
      possible_placements(ship_size).shuffle(random: @random).each do |coordinates|
        next if coordinates.any? { |coordinate| blocked.include?(coordinate) }

        next_blocked = blocked.dup
        coordinates.each do |row, column|
          (-1..1).each do |row_offset|
            (-1..1).each do |column_offset|
              neighbor = [row + row_offset, column + column_offset]
              if neighbor.all? { |value| value.between?(0, SIZE - 1) }
                next_blocked.add(neighbor)
              end
            end
          end
        end

        placements << Ship.new(coordinates)
        return true if place_ship_at(index + 1, next_blocked, placements)

        placements.pop
      end

      false
    end

    def possible_placements(ship_size)
      directions = ship_size == 1 ? [[0, 1]] : [[0, 1], [1, 0]]
      placements = []

      SIZE.times do |row|
        SIZE.times do |column|
          directions.each do |row_step, column_step|
            last_row = row + (ship_size - 1) * row_step
            last_column = column + (ship_size - 1) * column_step
            next unless last_row < SIZE && last_column < SIZE

            placements << ship_size.times.map do |offset|
              [row + offset * row_step, column + offset * column_step]
            end
          end
        end
      end

      placements
    end
  end
end
