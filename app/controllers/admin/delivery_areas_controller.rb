class Admin::DeliveryAreasController < Admin::ApplicationController
  def index
    @delivery_areas = DeliveryArea.order(:postal_code).page(params[:page])
    @total_pages = DeliveryArea.total_pages
  end

  def new
    @delivery_area = DeliveryArea.new
  end

  def edit
    @delivery_area = DeliveryArea.find(params.expect(:id))
  end

  def create
    @delivery_area = DeliveryArea.new(delivery_area_params)
    if @delivery_area.save
      redirect_to admin_delivery_areas_path, notice: "配達エリアを登録しました"
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @delivery_area = DeliveryArea.find(params.expect(:id))
    if @delivery_area.update(delivery_area_params)
      redirect_to admin_delivery_areas_path, notice: "配達エリアを更新しました"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    delivery_area = DeliveryArea.find(params.expect(:id))
    if delivery_area.destroy
      redirect_to admin_delivery_areas_path, notice: "配達エリアを削除しました", status: :see_other
    else
      redirect_to admin_delivery_areas_path, alert: delivery_area.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private

  def delivery_area_params
    params.expect(delivery_area: %i[name postal_code active])
  end
end
