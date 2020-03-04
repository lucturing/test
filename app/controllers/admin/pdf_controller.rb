class Admin::PdfController < AdminController
  before_action :require_admin
  layout false
  def preview
    @user = User.first
    @account = @user.accounts.first
    pdf_data = ERB.new(File.read("#{Rails.root}/app/views/pdfs/direct_deposit.html.erb")).result(binding)
    if params[:raw]
      render html: pdf_data.html_safe
    else
      pdf = WickedPdf.new.pdf_from_string(pdf_data)
      render body: pdf, content_type: 'application/pdf'
    end
  end
end