module UserValidation
  NAME_VALIDATOR = lambda do |value|
    value.is_a?(String) && (3..30).cover?(value.length) ? nil : "Ім'я повинно містити від 3 до 30 символів"
  end

  AGE_VALIDATOR = lambda do |value|
    value.is_a?(Integer) && (18..100).cover?(value) ? nil : 'Вік повинен бути від 18 до 100'
  end

  EMAIL_VALIDATOR = lambda do |value|
    value.is_a?(String) && /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/.match?(value) ? nil : 'Некоректний email'
  end

  PASSWORD_DIGIT_VALIDATOR = lambda do |value|
    value.is_a?(String) && /\d/.match?(value) ? nil : 'Пароль повинен містити хоча б одну цифру'
  end

  PASSWORD_UPPERCASE_VALIDATOR = lambda do |value|
    value.is_a?(String) && /[A-Z]/.match?(value) ? nil : 'Пароль повинен містити хоча б одну велику літеру'
  end

  def self.create_min_length_validator(length)
    lambda do |value|
      value.is_a?(String) && value.length >= length ? nil : "Значення повинно містити щонайменше #{length} символів"
    end
  end

  def self.validate(value, rules)
    rules.each_with_object([]) do |rule, errors|
      message = rule.call(value)
      errors << message unless message.nil?
    end
  end

  def self.validate_user(user, validators)
    errors = validators.each_with_object({}) do |(field, rules), result|
      next if field == :parent_email

      result[field] = validate(user[field], rules)
    end

    parent_email = user[:parent_email]
    parent_rules = validators[:parent_email] || validators[:email] || []
    errors[:parent_email] = []

    if user[:age].is_a?(Integer) && user[:age] < 21 && (parent_email.nil? || (parent_email.is_a?(String) && parent_email.strip.empty?))
      errors[:parent_email] << "Email одного з батьків є обов'язковим для користувачів молодше 21 року"
    elsif parent_email && !(parent_email.is_a?(String) && parent_email.strip.empty?)
      errors[:parent_email].concat(validate(parent_email, parent_rules))
    end

    errors
  end

  def self.process_users(users, &block)
    users.each { |user| block.call(user) }
  end
end

validators = {
  name: [UserValidation::NAME_VALIDATOR],
  age: [UserValidation::AGE_VALIDATOR],
  email: [UserValidation::EMAIL_VALIDATOR],
  password: [
    UserValidation.create_min_length_validator(8),
    UserValidation::PASSWORD_DIGIT_VALIDATOR,
    UserValidation::PASSWORD_UPPERCASE_VALIDATOR
  ],
  parent_email: [UserValidation::EMAIL_VALIDATOR]
}

users = [
  { name: 'Олена', age: 24, email: 'olena@example.com', password: 'Secure123' },
  { name: 'Ігор', age: 19, email: 'ihor@example.com', password: 'Ihorpass4', parent_email: 'parent@example.com' },
  { name: 'Я', age: 17, email: 'invalid-email', password: 'weak', parent_email: '' },
  { name: 'Марія', age: 20, email: 'maria@example.com', password: 'MariaPass7' }
]

report_results = Proc.new do |user|
  puts "Користувач #{user[:name].inspect}: #{UserValidation.validate_user(user, validators)}"
end

puts 'Результати перевірки користувачів:'
UserValidation.process_users(users, &report_results)
