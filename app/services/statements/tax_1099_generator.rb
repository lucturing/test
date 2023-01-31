module Statements
  class Tax1099Generator
    include ApplicationHelper
    attr_reader :account, :year, :skip_notifications

    def initialize(account:, year: 1.year.ago.year, skip_notifications: false)
      @account = account
      @year = year
      @skip_notifications = skip_notifications
    end

    def statement_date
      Date.parse("#{year}-01-01")
    end

    def primary_upstream_person_id
      @primary_upstream_person_id ||= account.tp_data.primary_person_id
    end

    def upstream_person
      @upstream_person ||=
        Vault::Client.new(context: 'fbo').person_api.get(id: psn).data
    end

    def tax_payer
      addy = OpenStruct.new(upstream_person.physical_address)
      OpenStruct.new(
        name: "#{upstream_person.first_name} #{upstream_person.last_name}",
        address_line_1: "#{addy.street_line_1} #{addy.street_line_2}",
        address_line_2: "#{addy.city}, #{addy.state} #{addy.postal_code}",
        tin: upstream_person.tin_last4
      )
    end

    earned_ids =
      Tran
        .where(
          occurred_at: 1.year.ago.beginning_of_year..1.year.ago.end_of_year,
          interest: true
        )
        .distinct(:account_id)
        .pluck(:account_id)
    get_tax =
      Account
        .where(id: earned_ids)
        .select do |a|
          a
            .trans
            .credit
            .where(
              occurred_at: 1.year.ago.beginning_of_year..1.year.ago.end_of_year,
              interest: true
            )
            .sum(:amount_in_cents) > 1000
        end
    closed = get_tax.select { |a| a.closed? }

    closed.map { |a| a.users.map { |u| u.accounts.open.count }.flatten }

    def interest_paid_in_cents
      @interest_paid_in_cents ||=
        account
          .trans
          .credit
          .where(
            occurred_at:
              statement_date.beginning_of_year..statement_date.end_of_year
          )
          .where(interest: true)
          .sum(:amount_in_cents)
    end

    def process
      return false if account.closed? || interest_paid_in_cents < 1000
      if Statement.exists?(
           account: account,
           date: statement_date,
           scope: 'tax_document'
         )
        return false
      end
      write_temp_file
      response = uploader.process
      if response
        statement =
          Statement.create(
            account: account,
            date: statement_date,
            scope: 'tax_document',
            url: file_name,
            name: "#{year} 1099 Form"
          )
      end
    end

    # def uploader
    #   SecureFiles::StatementsUploader.new(
    #     file: File.open(file_path),
    #     file_name: file_name
    #   )
    # end

    def pdf_data
      @pdf ||=
        WickedPdf.new.pdf_from_string(
          html_data,
          margin: {
            top: 0,
            bottom: 0,
            left: 0,
            right: 0
          },
          background: true
        )
    end

    def html_data
      ERB
        .new(File.read("#{Rails.root}/app/views/pdfs/tax_1099.html.erb"))
        .result(binding)
    end

    def render(args)
      if args.is_a?(String)
        ERB.new(file_content_for(args)).result(binding)
      else
        if args[:partial]
          sp = args[:partial].split('/')
          l = sp.length
          path = sp[0...l - 1]
          path << "_#{sp.last}"
          ERB.new(file_content_for(path.join('/'))).result(binding)
        else
          ''
        end
      end
    end

    def file_content_for(partial)
      File.read(
        "#{Rails.root}/app/views/pdfs/statements/tax_1099/#{partial}.html.erb"
      )
    end

    def file_name
      @file_name ||= "#{SecureRandom.hex}-1099-#{year}-#{Time.current.to_i}.pdf"
    end

    def write_temp_file
      File.open(file_path, 'wb') { |f| f << pdf_data }
    end

    def file_path
      @file_path ||= "#{Rails.root}/tmp/#{file_name}"
    end
  end
end
