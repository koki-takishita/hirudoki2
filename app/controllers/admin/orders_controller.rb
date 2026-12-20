class Admin::OrdersController < Admin::ApplicationController
  def index
    orders = Order.served_on(params[:served_on])
    @total_pages = orders.total_pages
    @orders = orders.eager_load(:daily_menu).preload(:user, daily_menu: :bento)
                    .order("daily_menus.served_on": :desc, id: :desc).page(params[:page])
  end

  def show
    @order = Order.find(params.expect(:id))
  end

  def update
    @order = Order.find(params.expect(:id))
    if @order.update(order_params)
      redirect_to admin_order_path(@order), notice: "ステータスを変更しました"
    else
      @order.restore_attributes
      render :show, status: :unprocessable_content
    end
  end

  private

  def order_params
    params.expect(order: %i[status])
  end
end
