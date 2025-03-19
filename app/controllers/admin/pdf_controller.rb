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
            end,
          bank:
            Bank.default_bank ||
              Bank.new(
                full_name: 'Bank of Kevin',
                street_address_1: '123 Some Rd.',
                street_address_2: 'Apt 5',
                city: 'Deadville',
                state_abbr: 'UT',
                postal_code: '19191'
              )
        )
      end

    Caching::SimpleValue.new(@account.routing_cache_key).set('102030405')
    Caching::SimpleValue
      .new(@account.account_number_cache_key)
      .set('1234567890')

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
    return tax_1099_generator if params[:code] == '1099'

    statement_generator
  end

  def tax_1099_generator
    account =
      OpenStruct.new(
        id: 1,
        trans:
          # this is silly... but it works :/
          OpenStruct.new(
            credit:
              OpenStruct.new.tap do |os|
                os.define_singleton_method(:where) do |*_args|
                  OpenStruct.new.tap do |os2|
                    os2.define_singleton_method(:where) do |*_args|
                      OpenStruct.new.tap do |tx_proxy|
                        tx_proxy.define_singleton_method(:sum) do |_property|
                          1000
                        end
                      end
                    end
                  end
                end
              end
          ),
        bank:
          Bank.new(
            name: 'Bank of Kevin',
            street_address_1: '123 Some Rd.',
            street_address_2: 'Apt 5',
            city: 'Deadville',
            state_abbr: 'UT',
            postal_code: '19191'
          )
      )

    upserter =
      Statements::Tax1099Generator.new(
        account:,
        year: params[:year],
        skip_notifications: true
      )
    upserter.instance_variable_set(
      :@upstream_person,
      OpenStruct.new(
        first_name: 'Bob',
        last_name: "D'Builder",
        tin_last4: '1234',
        physical_address:
          OpenStruct.new(
            street_line_1: '123 Some Rd.',
            street_line_2: 'Apt 5',
            city: 'Shingle Springs',
            state: 'CA',
            postal_code: '95682'
          )
      )
    )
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
        Account.fbo.last
      end

    unless account
      return(
        render html:
                 "<html><body><img src='https://c.tenor.com/hYVsWvkpdrMAAAAC/you-didnt-say-the-magic-word-ah-ah.gif' /><br /><p>Your account id is wrong. Try again.</p></body></html>"
                   .html_safe
      )
    end

    render html:
                 "<html><body><img src='https://c.tenor.com/hYVsWvkpdrMAAAAC/you-didnt-say-the-magic-word-ah-ah.gif' /><br /><p>No bueno homie.</p></body></html>"
                   .html_safe

    # upserter =
    #   Statements::Upserter.new(
    #     account:,
    #     month: params[:month] || Date.current.month,
    #     year: params[:year] || Date.current.year,
    #     midmonth: params[:midmonth].present?
    #   )
    # if params[:raw]
    #   render html: upserter.html_data.html_safe
    # else
    #   render body: upserter.pdf_data, content_type: 'application/pdf'
    # end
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
      Sentry.capture_message(e)
    end

    unless response || response.status != 200
      return(
        render status: 503,
               body:
                 'That statement is currently unavailable. Please try again later. If the problem persists, please contact concierge@askzeta.com'
      )
    end
    send_data response.body, filename: 'tp_statement_preview.pdf', type: :pdf
  end
end
