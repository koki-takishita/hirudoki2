class Admin::DailyMenusController < Admin::ApplicationController
  def index
    @daily_menus = DailyMenu.preload(:bento).order(served_on: :desc, id: :desc).page(params[:page])
    @total_pages = DailyMenu.total_pages
  end

  def new
    @daily_menu = DailyMenu.new
  end

  def edit
    @daily_menu = DailyMenu.find(params.expect(:id))
  end

  def create
    @daily_menu = DailyMenu.new(daily_menu_params)
    if @daily_menu.save
      redirect_to admin_daily_menus_path, notice: "献立を登録しました"
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @daily_menu = DailyMenu.find(params.expect(:id))
    if @daily_menu.update(daily_menu_params)
      redirect_to admin_daily_menus_path, notice: "献立を更新しました"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    daily_menu = DailyMenu.find(params.expect(:id))
    if daily_menu.destroy
      redirect_to admin_daily_menus_path, notice: "献立を削除しました", status: :see_other
    else
      redirect_to admin_daily_menus_path, alert: daily_menu.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private

  def daily_menu_params
    params.expect(daily_menu: %i[served_on bento_id capacity])
  end
end
