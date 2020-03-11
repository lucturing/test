class Admin::QuotesController < AdminController
  before_action :require_admin

  def index
    @quotes = Quote.order(updated_at: :desc)
  end

  def new
    @quote = Quote.new
  end

  def edit
    @quote = Quote.find(params[:id])
  end

  def create
    @quote = Quote.create(quote_params)

    if @quote.persisted?
      redirect_to admin_quotes_path, alert: "Quote was added!"
    else
      render :new, alert: "Quote could not be created: #{@quote.errors.full_messages}"
    end
  end

  def update
    @quote = Quote.find(params[:id])

    if @quote.update(quote_params)
      redirect_to admin_quotes_path, alert: "Quote was updated"
    else
      render :edit, alert: "Quote could not be updated: #{@quote.errors.full_messages}"
    end
  end

  def destroy
    quote = Quote.find(params[:id])

    if quote.destroy
      redirect_to admin_quotes_path, alert: 'Quote was removed.'
    else
      redirect_to admin_quotes_path, alert: "Quote could not be removed."
    end
  end

  def quote_params
    params.require(:quote).permit(:title, :author)
  end
end