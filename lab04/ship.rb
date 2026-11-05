require 'set'

module Battleship
  class Ship
    attr_reader :coordinates

    def initialize(coordinates)
      @coordinates = coordinates.map(&:dup).to_set
      @hits = Set.new
    end

    def occupies?(coordinate)
      @coordinates.include?(coordinate)
    end

    def hit(coordinate)
      @hits.add(coordinate)
    end

    def sunk?
      @hits.length == @coordinates.length
    end
  end
end
