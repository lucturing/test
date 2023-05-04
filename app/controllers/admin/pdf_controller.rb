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
          legal_first_name: 'Test',
          profile:
            OpenStruct.new(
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
    if params[:code] == '1099'
      return tax_1099_generator
    else
      return statement_generator
    end
  end

  def tax_1099_generator
    account =
      OpenStruct.new(
        account_number: '918145156',
        taxpayer_id: '123-12-1234',
        bank:
          OpenStruct.new(
            name: 'Bank of Kevin',
            street_address_1: '123 Some Rd.',
            street_address_2: 'Apt 5',
            city: 'Deadville',
            state_abbr: 'UT',
            postal_code: '19191'
          )
      )

    upserter =
      Statements::Tax1099Generator.new(account: account, year: params[:year])
    if params[:raw]
      render html: upserter.html_data.html_safe
    else
      render body: upserter.pdf_data, content_type: 'application/pdf'
    end
  end

  def statement_generator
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

  def tp_statement
    connection =
      Faraday.new(
        url: Base64.decode64(CGI.unescape(params[:url]))
      ) do |connection|
        connection.adapter Faraday.default_adapter
        connection.basic_auth(
          ENV.fetch('TP_FBO_KEY'),
          ENV.fetch('TP_FBO_SECRET')
        )
        connection.options[:open_timeout] = 5
        connection.options[:timeout] = 15
      end

    begin
      response =
        connection.get do |req|
          req.headers['Content-Type'] = 'application/json'
        end
    rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
      Raven.capture_message(e)
    end

    unless response || response.status != 200
      return(
        render status: 503,
               body:
                 'That statement is currently unavailable. Please try again later. If the problem persists, please contact vip@askzeta.com'
      )
    end
    send_data response.body, filename: 'tp_statement_preview.pdf', type: :pdf
  end
end
