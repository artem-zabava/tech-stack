require 'json'

RAISIN_MARKERS = ['o', 'о'].freeze


def cut_cake(input_rows)
  raise ArgumentError, 'Cake cannot be empty.' if input_rows.empty?

  rows = input_rows.map(&:chars)
  row_count = rows.length
  column_count = rows.first.length

  raise ArgumentError, 'All cake rows must have the same length.' if column_count.zero? || rows.any? { |row| row.length != column_count }
  raise ArgumentError, 'Only dots and raisin markers (o or о) are allowed.' if rows.flatten.any? { |cell| cell != '.' && !RAISIN_MARKERS.include?(cell) }

  raisin_count = rows.flatten.count { |cell| RAISIN_MARKERS.include?(cell) }
  raise ArgumentError, 'Raisin count must be between 2 and 9.' unless raisin_count.between?(2, 9)

  total_area = row_count * column_count
  return nil unless (total_area % raisin_count).zero?

  piece_area = total_area / raisin_count
  occupied = Array.new(row_count) { Array.new(column_count, false) }
  dimensions = (1..row_count).filter_map do |height|
    next unless (piece_area % height).zero?

    width = piece_area / height
    [height, width] if width <= column_count
  end.sort_by { |height, width| -width }

  search = lambda do |covered_cells, pieces|
    return pieces.dup if covered_cells == total_area

    first_cell = first_uncovered_cell(occupied, row_count, column_count)
    row, column = first_cell

    dimensions.each do |height, width|
      first_top = [0, row - height + 1].max
      last_top = [row, row_count - height].min
      first_left = [0, column - width + 1].max
      last_left = [column, column_count - width].min

      (first_top..last_top).each do |top|
        (first_left..last_left).each do |left|
          rectangle = { top: top, left: left, height: height, width: width }
          next unless valid_piece?(rows, occupied, rectangle)

          mark_piece(occupied, rectangle, true)
          pieces << rectangle
          result = search.call(covered_cells + piece_area, pieces)
          return result if result

          pieces.pop
          mark_piece(occupied, rectangle, false)
        end
      end
    end

    nil
  end

  rectangles = search.call(0, [])
  return nil unless rectangles

  rectangles.map do |rectangle|
    rows[rectangle[:top], rectangle[:height]].map do |row|
      row[rectangle[:left], rectangle[:width]].join
    end
  end
end


def first_uncovered_cell(occupied, row_count, column_count)
  row_count.times do |row|
    column_count.times do |column|
      return [row, column] unless occupied[row][column]
    end
  end
end


def valid_piece?(rows, occupied, rectangle)
  raisin_count = 0

  rectangle[:top].upto(rectangle[:top] + rectangle[:height] - 1) do |row|
    rectangle[:left].upto(rectangle[:left] + rectangle[:width] - 1) do |column|
      return false if occupied[row][column]

      raisin_count += 1 if RAISIN_MARKERS.include?(rows[row][column])
      return false if raisin_count > 1
    end
  end

  raisin_count == 1
end


def mark_piece(occupied, rectangle, value)
  rectangle[:top].upto(rectangle[:top] + rectangle[:height] - 1) do |row|
    rectangle[:left].upto(rectangle[:left] + rectangle[:width] - 1) do |column|
      occupied[row][column] = value
    end
  end
end


def main
  rows = STDIN.each_line.map(&:strip).reject(&:empty?)
  pieces = cut_cake(rows)

  if pieces.nil?
    warn 'Could not divide the cake into equal-area rectangles with exactly one raisin each.'
    return 1
  end

  puts JSON.pretty_generate(pieces)
  0
rescue ArgumentError => error
  warn "Error: #{error.message}"
  1
end

exit(main) if $PROGRAM_NAME == __FILE__
