WORD_PATTERN = /[\p{L}\p{N}]+(?:['’][\p{L}\p{N}]+)*/
CHOICES = %w[камінь ножиці папір].freeze
BEATS = { 'камінь' => 'ножиці', 'ножиці' => 'папір', 'папір' => 'камінь' }.freeze

def word_stats(text)
  words = text.scan(WORD_PATTERN)

  {
    word_count: words.size,
    longest_word: words.max_by(&:length),
    unique_word_count: words.map(&:downcase).tally.size
  }
end

def play_game
  secret = rand(1..100)
  attempts = 0
  puts 'Я загадав число від 1 до 100.'

  loop do
    print 'Ваше число (1–100): '
    input = gets
    return if input.nil?

    guess = Integer(input, exception: false)

    if guess.nil?
      puts 'Введіть ціле число.'
      next
    elsif !guess.between?(1, 100)
      puts 'Число має бути в межах від 1 до 100.'
      next
    end

    attempts += 1

    if guess < secret
      puts 'Загадане число більше.'
    elsif guess > secret
      puts 'Загадане число менше.'
    else
      puts "Вгадано! Кількість спроб: #{attempts}."
      return attempts
    end
  end
end

def score_line(score)
  "Перемоги користувача: #{score[:user_wins]}, комп’ютера: #{score[:computer_wins]}, нічиї: #{score[:draws]}, раунди: #{score[:rounds]}."
end

def play_rps
  score = { user_wins: 0, computer_wins: 0, draws: 0, rounds: 0 }
  puts 'Гра «Камінь, ножиці, папір». Введіть «вихід», щоб завершити.'

  loop do
    print 'Ваш вибір (камінь/ножиці/папір/вихід): '
    user_choice = gets&.strip&.downcase
    break if user_choice.nil? || user_choice == 'вихід'

    unless CHOICES.include?(user_choice)
      puts 'Невірний вибір. Спробуйте ще раз.'
      next
    end

    computer_choice = CHOICES.sample
    puts "Вибір комп’ютера: #{computer_choice.capitalize}."

    if user_choice == computer_choice
      score[:draws] += 1
      puts 'Нічия!'
    elsif BEATS[user_choice] == computer_choice
      score[:user_wins] += 1
      puts 'Ви перемогли!'
    else
      score[:computer_wins] += 1
      puts 'Комп’ютер переміг!'
    end

    score[:rounds] += 1
    puts "Статистика: #{score_line(score)}"
  end

  puts "Підсумок: #{score_line(score)}"
  score
end

def run_word_stats
  print 'Введіть текст: '
  text = gets&.chomp
  return if text.nil?

  stats = word_stats(text)
  longest = stats[:longest_word] || 'немає'
  puts "Слів: #{stats[:word_count]}, найдовше слово: #{longest}, унікальних слів: #{stats[:unique_word_count]}."
end

def main
  loop do
    puts "\nОберіть завдання:"
    puts '1 — статистика слів'
    puts '2 — вгадай число'
    puts '3 — камінь, ножиці, папір'
    puts '0 — завершити'
    print 'Ваш вибір: '

    case gets&.strip
    when '1' then run_word_stats
    when '2' then play_game
    when '3' then play_rps
    when nil, '0' then break
    else puts 'Невірний пункт меню.'
    end
  end
end

main if $PROGRAM_NAME == __FILE__
