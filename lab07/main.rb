module OrderProcessor
  def self.filter_orders(orders)
    orders.select { |order| yield order }
  end

  def self.apply_discount(order, rule)
    order.merge(amount: rule.call(order).round(2))
  end

  def self.process_orders(orders, operation)
    orders.each(&operation)
  end

  def self.statistics(orders)
    paid_orders = filter_orders(orders) { |order| order[:status] == :paid }
    amounts = orders.map { |order| order[:amount] }
    total_amount = amounts.reduce(0, :+)
    paid_amounts = paid_orders.map { |order| order[:amount] }
    paid_total = paid_amounts.reduce(0, :+)

    {
      total_count: orders.length,
      paid_count: paid_orders.length,
      total_amount: total_amount,
      average_amount: orders.empty? ? 0 : (total_amount.to_f / orders.length).round(2),
      paid_total: paid_total,
      paid_average: paid_orders.empty? ? 0 : (paid_total.to_f / paid_orders.length).round(2)
    }
  end
end

orders = [
  { id: 1, customer: 'Ivan', amount: 1200, status: :paid, category: :electronics },
  { id: 2, customer: 'Maria', amount: 800, status: :pending, category: :books },
  { id: 3, customer: 'Oleg', amount: 1500, status: :paid, category: :books },
  { id: 4, customer: 'Anna', amount: 500, status: :cancelled, category: :clothing }
]

high_value_discount = ->(order) { order[:amount] > 1000 ? order[:amount] * 0.9 : order[:amount] }
books_discount = ->(order) { order[:category] == :books ? order[:amount] * 0.95 : order[:amount] }
electronics_discount = ->(order) { order[:category] == :electronics ? order[:amount] * 0.85 : order[:amount] }

paid_orders = OrderProcessor.filter_orders(orders) { |order| order[:status] == :paid }
puts 'Оплачені замовлення:'
OrderProcessor.process_orders(paid_orders, Proc.new do |order|
  puts "Замовлення #{order[:id]}: #{order[:customer]}, #{order[:amount]} грн, #{order[:status]}"
end)

puts "\nЗнижки:"
[
  ['10% для замовлення понад 1000 грн', orders[2], high_value_discount],
  ['5% для категорії books', orders[1], books_discount],
  ['15% для категорії electronics', orders[0], electronics_discount]
].each do |label, order, rule|
  discounted_order = OrderProcessor.apply_discount(order, rule)
  puts "#{label}: #{order[:amount]} -> #{discounted_order[:amount]} грн"
end
puts "Початкова сума замовлення 1: #{orders[0][:amount]} грн"

summary = OrderProcessor.statistics(orders)
puts "\nСтатистика:"
puts "Усього замовлень: #{summary[:total_count]}"
puts "Оплачених замовлень: #{summary[:paid_count]}"
puts "Загальна вартість усіх замовлень: #{summary[:total_amount]} грн"
puts "Середня вартість замовлення: #{summary[:average_amount]} грн"
puts "Загальна вартість оплачених замовлень: #{summary[:paid_total]} грн"
puts "Середня вартість оплаченого замовлення: #{summary[:paid_average]} грн"
