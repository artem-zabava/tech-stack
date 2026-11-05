INITIAL_BOARD = [
  [1, 0, 0, 4],
  [0, 4, 1, 0],
  [2, 0, 0, 3],
  [0, 3, 2, 0]
].freeze


def create_board
  INITIAL_BOARD.map(&:dup)
end


def display_board(board)
  puts '    1 2 | 3 4'
  puts '  +---+---+'
  board.each_with_index do |row, index|
    puts "#{index + 1} | #{row[0].zero? ? '.' : row[0]} #{row[1].zero? ? '.' : row[1]} | #{row[2].zero? ? '.' : row[2]} #{row[3].zero? ? '.' : row[3]} |"
    puts '  +---+---+' if index.odd?
  end
end


def parse_move(input)
  parts = input.strip.split
  return :quit if parts.length == 1 && parts[0].downcase == 'q'
  return nil unless parts.length == 3 && parts.all? { |part| part.match?(/\A\d+\z/) }

  row, column, value = parts.map(&:to_i)
  return nil unless row.between?(1, 4) && column.between?(1, 4) && value.between?(1, 4)

  [row - 1, column - 1, value]
end


def given_cell?(row, column)
  !INITIAL_BOARD[row][column].zero?
end


def valid_move?(board, row, column, value)
  row_valid = board[row].each_with_index.none? { |cell, index| index != column && cell == value }
  column_valid = board.each_with_index.none? { |line, index| index != row && line[column] == value }
  box_row = (row / 2) * 2
  box_column = (column / 2) * 2
  box_valid = 2.times.none? do |row_offset|
    2.times.any? do |column_offset|
      other_row = box_row + row_offset
      other_column = box_column + column_offset
      [other_row, other_column] != [row, column] && board[other_row][other_column] == value
    end
  end

  row_valid && column_valid && box_valid
end


def complete?(board)
  board.flatten.none?(&:zero?)
end


def play
  board = create_board

  loop do
    display_board(board)
    print 'Введіть рядок, стовпець і число (1–4) через пробіл або q для виходу: '
    input = STDIN.gets

    unless input
      puts '\nВведення завершено. Гру завершено.'
      return 0
    end

    move = parse_move(input)
    if move == :quit
      puts 'Гру завершено.'
      return 0
    end

    unless move
      puts 'Помилка: введіть три числа від 1 до 4 або q.'
      next
    end

    row, column, value = move
    if given_cell?(row, column)
      puts 'Помилка: початкове число змінювати не можна.'
      next
    end

    unless valid_move?(board, row, column, value)
      puts 'Помилка: число порушує правила рядка, стовпця або блока 2×2.'
      next
    end

    board[row][column] = value
    if complete?(board)
      display_board(board)
      puts 'Вітаємо! Судоку розв’язано.'
      return 0
    end
  end
end


exit(play) if $PROGRAM_NAME == __FILE__
