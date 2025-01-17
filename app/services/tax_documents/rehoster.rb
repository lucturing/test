module TaxDocuments
  class Rehoster
    attr_reader :tax_document

    delegate :upstream_data, :year, :account, to: :tax_document

    def initialize(tax_document:)
      @tax_document = tax_document
    end

    def file_name
      @file_name ||= "#{SecureRandom.hex(8)}-#{account.tp_id}-pm-#{year}.pdf"
    end

    def file_path
      @file_path ||= "#{Rails.root}/tmp/#{file_name}"
    end

    def tmp_file
      return @tmp_file if @tmp_file

      `curl -u #{ENV.fetch('TP_FBO_KEY')}:#{ENV.fetch('TP_FBO_SECRET')} #{url} -o #{file_path}`
      @tmp_file = File.open(file_path)
    end

    def uploader
      @uploader ||=
        SecureFiles::StatementsUploader.new(
          file: tmp_file,
          file_name:
        )
    end

    def process
      return false if tax_document.statement.present?
      return false unless url.present?

      return false unless uploader.process

      statement =
        Statement.create(
          account:,
          date: "#{year}-12-31",
          scope: 'tax_document',
          url: file_name,
          name:
            "#{year} 1099-INT (#{account.mask.to_s.rjust(4, '0')})"
        )
      return unless statement.persisted?

      tax_document.update(
        rehosted_at: Time.current,
        statement:
      )
    end

    def url
      @url ||= upstream_data.url
    end
  end
end
