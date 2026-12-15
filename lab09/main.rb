class EventBus
  include Enumerable

  def initialize
    @subscribers = Hash.new { |events, event| events[event] = [] }
    @filters = Hash.new { |events, event| events[event] = [] }
    @middlewares = []
    @stats = { published_events: 0, successful_handlers: 0, errors: 0, rejected_events: 0 }
    @next_id = 0
    @error_handler = nil
  end

  def each
    return enum_for(:each) unless block_given?

    @subscribers.each do |event, handlers|
      handlers.each { |id, handler| yield [event, id, handler] }
    end
    self
  end

  def subscribe(event, &block)
    raise ArgumentError, 'A subscriber block is required' unless block

    @next_id += 1
    @subscribers[event] << [@next_id, block]
    @next_id
  end

  def unsubscribe(event, id)
    handlers = @subscribers[event]
    original_size = handlers.size
    handlers.reject! { |subscriber_id, _handler| subscriber_id == id }
    handlers.size < original_size
  end

  def use(middleware)
    raise ArgumentError, 'Middleware must be a Proc or Lambda' unless middleware.is_a?(Proc)

    @middlewares << middleware
    self
  end

  def add_filter(event, predicate)
    raise ArgumentError, 'Filter must be a Lambda' unless predicate.is_a?(Proc) && predicate.lambda?

    @filters[event] << predicate
    self
  end

  def on_error(&block)
    @error_handler = block
    self
  end

  def publish(event, payload)
    @stats[:published_events] += 1
    unless @filters[event].all? { |predicate| predicate.call(payload) }
      @stats[:rejected_events] += 1
      return false
    end

    @subscribers[event].dup.each do |id, handler|
      terminal_handler = lambda do |value|
        result = handler.call(value)
        @stats[:successful_handlers] += 1
        result
      end
      pipeline = @middlewares.reverse.reduce(terminal_handler) do |next_handler, middleware|
        ->(value) { middleware.call(value, next_handler) }
      end

      begin
        pipeline.call(payload)
      rescue StandardError => error
        @stats[:errors] += 1
        begin
          @error_handler&.call(event, error, id)
        rescue StandardError
        end
      end
    end
    true
  end

  def stats
    @stats.each_with_object({}) { |(key, value), result| result[key] = value }
  end

  def self.create_rate_limiter(limit)
    raise ArgumentError, 'Limit must be a non-negative integer' unless limit.is_a?(Integer) && limit >= 0

    remaining = limit
    lambda do |_payload|
      next false if remaining.zero?

      remaining -= 1
      true
    end
  end
end

bus = EventBus.new
bus.use(Proc.new do |payload, next_handler|
  next_handler.call(payload.merge(processed: true))
end)
bus.add_filter(:message, ->(payload) { payload[:text].is_a?(String) })
bus.add_filter(:message, EventBus.create_rate_limiter(2))
bus.on_error do |event, error, subscriber_id|
  puts "Помилка події #{event.inspect}, підписник #{subscriber_id}: #{error.message}"
end

bus.subscribe(:message) do |payload|
  puts "Отримано: #{payload[:text]} (оброблено: #{payload[:processed]})"
end
failing_subscriber_id = bus.subscribe(:message) do |payload|
  raise 'Помилка демонстраційного обробника' if payload[:text] == 'помилка'

  puts "Другий обробник: #{payload[:text]}"
end

puts "Публікація 1: #{bus.publish(:message, { text: 'привіт' })}"
puts "Публікація 2: #{bus.publish(:message, { text: 'помилка' })}"
puts "Публікація 3: #{bus.publish(:message, { text: 'ліміт' })}"
puts "Відписка: #{bus.unsubscribe(:message, failing_subscriber_id)}"
puts "Підписників: #{bus.count}"
puts "Статистика: #{bus.stats}"
