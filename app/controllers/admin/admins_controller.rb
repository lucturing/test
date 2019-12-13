class Admin::AdminsController < AdminController
  before_action :find_admin, only: [:show, :edit, :update, :destroy]

  def index
    @admins = Admin.order(:id)
  end

  def show; end

  def new
    @admin = Admin.new
  end

  def create
    @admin = Admin.new(admin_attributes.merge(creator_id: current_admin.id))

    if @admin.save
      redirect_to admin_admins_path, notice: "You successfully created #{@admin.email}'s account'"
    else
      render :new, alert: "#{@admin.email} could not be created. #{@admin.errors.full_messages}"
    end
  end

  def edit; end

  def update
    @admin = Admin.find(params[:id])

    if @admin.update(admin_attributes)
      redirect_to admin_admin_path(@admin), notice: "#{@admin.email} was successfully updated"
    else
      render :edit, alert: "#{@admin.email} could not be saved: #{@admin.errors.full_messages}"
    end
  end

  def destroy

  end

  def admin_attributes
    params.require(:admin).permit(:first_name, :last_name, :email, :password, :password_confirmation)
  end

  def find_admin
    @admin = Admin.find(params[:id])
  end
end