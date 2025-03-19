module Statements
  class TpGenerator
    include ApplicationHelper

    attr_reader :account, :date

    def initialize(account:, month:, year:)
      @account = account
      @date = Date.parse("#{year}-#{month}-01")
    end

    def process(notify_owners: false)
      return false unless snapshot.present?

      unless response.data&.url.present?
        ErrorLog.create(
          message: "Failed to TP generate statement for account #{account.id}",
          data: {
            generate_params:,
            response:
          },
          source: account
        )
        return false
      end

      unless statement.save
        ErrorLog.create(
          message: "Failed to save statement for account #{account.id}",
          data: response,
          source: account
        )
      end

      statement.update(external_url: response.data.url)

      if rehoster.process
        statement.update(url: rehoster.file_name)

        if notify_owners
          account.owners.each do |user|
            key = "account_statement_notification.#{user.id}"

            RedisMutex.with_lock(key) do
              cache = Caching::SimpleValue.new(
                key,
                expire_in: 36.hours
              )
              next if cache.value == 'true'

              cache.set(true)
              AccountMailer.monthly_statement(user:, date:).deliver
            rescue RedisMutex::LockError
              next
            end
          end
        end
      else
        statement.destroy
        false
      end
    end

    def statement
      @statement ||= Statement.new(
        account:,
        date:,
        scope: 'monthly_statement',
        name: date.strftime('%b - %Y')
      )
    end

    def rehoster
      @rehoster ||= TpRehoster.new(
        url: response.data.url,
        statement:
      )
    end

    def response
      @response ||= account.vault_client.statement_api.generate(
        account_id: account.tp_id, data: generate_params
      )
    end

    def snapshot
      @snapshot ||= account.monthly_account_snapshots.find_by(
        year: date.year,
        month: date.month
      )
    end

    # TP generates the statement for the month before the one provided, e.g. if you provide
    # 2025-02 it will generate for 2025-01-01 through 2025-01-31
    def date_for_tp
      (date + 1.month).strftime('%Y-%m')
    end

    def generate_params
      {
        account_id: account.tp_id,
        apy: format('%.2f', (convert_apr_to_apy(snapshot.interest_rate) * 100)),
        date: date_for_tp,
        email_address: 'support@askzeta.com',
        footnote:,
        interest_earned: cents_to_dollars(snapshot.interest_amount_in_cents),
        logo_file_id: Treasury::Utils::ZETA_LOGO_FILE_ID,
        org_legal_name: 'Zeta',
        phone_number: '(650) 480-1908',
        physical_address: {
          street_line_1: '2261 Market Street',
          street_line_2: '#4718',
          city: 'San Francisco',
          state: 'CA',
          postal_code: '94114'
        },
        support_url: 'https://www.askzeta.com',
        type: 'monthly'
      }
    end

    def footnote
      <<~DESC
        In Case of Errors or Questions About Your Electronic Transfers, write us at 2261 Market Street #4718 San Francisco, CA 94114 or E-mail us at support@askzeta.com or call us at +1 (650) 480-1908 as soon as you can, if you think your statement or receipt is wrong or if you need more information about a transfer listed on the statement or receipt. We must hear from you no later than 60 days after we sent the FIRST statement on which the problem or error appeared.

        - Tell us your name and account number (if any).
        - Describe the error or the transfer you are unsure about, and explain as clearly as you can why you believe it is an error or why you need more information.
        - Tell us the dollar amount of the suspected error.

        If you tell us orally, we may require that you send us your complaint or question in writing within 10 business days.

        We will determine whether an error occurred within 10 business days after we hear from you and will correct any error promptly. If we need more time, however, we may take up to 45 days to investigate your complaint or question. If we decide to do this, we will credit your account within 10 business days for the amount you think is in error, so that you will have the use of the money during the time it takes us to complete our investigation. If we ask you to put your complaint or question in writing and we do not receive it within 10 business days, we may not credit your account.

        For errors involving new accounts, point-of-sale, or foreign-initiated transactions, we may take up to 90 days to investigate your complaint or question. For new accounts, we may take up to 20 business days to credit your account for the amount you think is in error.

        We will tell you the results within three business days after completing our investigation. If we decide that there was no error, we will send you a written explanation. You may ask for copies of the documents that we used in our investigation.

        Zeta is a financial technology company, not a bank. Banking services provided by Piermont Bank; Member FDIC. All deposit accounts of the same ownership and/or vesting held at the issuing bank are combined and insured under an FDIC Certificate of $250,000 per depositor. The Zeta Mastercard® Debit Card is issued by Piermont Bank, Member FDIC, pursuant to license by Mastercard International Incorporated and can be used everywhere Mastercard is accepted.
      DESC
    end
  end
end
