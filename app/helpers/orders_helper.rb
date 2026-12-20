module OrdersHelper
  def order_status_text(order)
    case order.status
    when "ordered" then "注文済"
    when "received" then "受取済"
    when "canceled" then "キャンセル済"
    else raise ArgumentError, "unknown status: #{order.status}"
    end
  end

  def order_status_options
    [%w[注文済 ordered], %w[受取済 received], %w[キャンセル済 canceled]]
  end
end
