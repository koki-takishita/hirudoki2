class Admin::BentosController < Admin::ApplicationController
  def index
    @bentos = Bento.preload(image_attachment: :blob).order(display_order: :asc, id: :asc).page(params[:page])
    @total_pages = Bento.total_pages
  end

  def new
    @bento = Bento.new
  end

  def edit
    @bento = Bento.find(params.expect(:id))
  end

  def create
    @bento = Bento.new(bento_params)
    if @bento.save
      redirect_to admin_bentos_path, notice: "弁当を登録しました"
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @bento = Bento.find(params.expect(:id))
    if @bento.update(bento_params)
      redirect_to admin_bentos_path, notice: "弁当を更新しました"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    bento = Bento.find(params.expect(:id))
    if bento.destroy
      redirect_to admin_bentos_path, notice: "弁当を削除しました", status: :see_other
    else
      redirect_to admin_bentos_path, alert: bento.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private

  def bento_params
    params.expect(bento: %i[name description bento_type price on_sale display_order image])
  end
end
