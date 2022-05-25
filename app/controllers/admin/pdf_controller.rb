class Admin::PdfController < AdminController
  before_action :require_admin
  layout false
  def preview
    @account =
      if params[:account_id]
        Account.find_by(id: params[:account_id])
      else
        Account.new(
          bank_client:
            if params[:piermont] == 'true'
              Vault::Client::TP_FBO_KEY
            else
              Vault::Client::TP_MISER_KEY
            end
        )
      end

    @user =
      if params[:account_id] && params[:user_id]
        @account.users.select { |u| u.id == params[:user_id].to_i }.first
      else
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
              zipcode: '12543',
              bank: Bank.first
            )
        )
      end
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

  def account_statement
    account =
      if params[:account_id]
        Account.find_by(id: params[:account_id])
      elsif ENV['SERVER_ENV'] == 'production'
        User.kevin.accounts.fbo.last
      else
        Account.fbo.sample(1).first
      end

    unless account
      return(
        render html:
                 "<html><body><img src='https://c.tenor.com/hYVsWvkpdrMAAAAC/you-didnt-say-the-magic-word-ah-ah.gif' /><br /><p>Your account id is wrong. Try again.</p></body></html>"
                   .html_safe
      )
    end

    upserter =
      Statements::Upserter.new(
        account: account,
        month: params[:month] || Date.current.month,
        year: params[:year] || Date.current.year,
        midmonth: params[:midmonth].present?
      )
    if params[:raw]
      render html: upserter.html_data.html_safe
    else
      render body: upserter.pdf_data, content_type: 'application/pdf'
    end
  end
end
