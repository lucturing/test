class Admin::PdfController < AdminController
  before_action :require_admin
  layout false
  def preview
    @user =
      OpenStruct.new(
        first_name: 'Test',
        last_name: 'User',
        profile:
          OpenStruct.new(
            legal_first_name: 'Test',
            street_address_1: '10 Something St',
            street_address_2: 'Apt 2',
            city: 'Banana Hut',
            state: 'Wisconsin',
            zipcode: '12543'
          )
      )
    @account =
      Account.new(
        bank_client:
          if params[:piermont] == 'true'
            Vault::Client::TP_FBO_KEY
          else
            Vault::Client::TP_MISER_KEY
          end
      )
    pdf_data =
      ERB
        .new(File.read("#{Rails.root}/app/views/pdfs/direct_deposit.html.erb"))
        .result(binding)
    if params[:raw]
      render html: pdf_data.html_safe
    else
      pdf = WickedPdf.new.pdf_from_string(pdf_data)
      render body: pdf, content_type: 'application/pdf'
    end
  end
end
