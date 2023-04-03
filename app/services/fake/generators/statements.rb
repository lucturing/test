module Fake
  module Generators
    class Statements
      attr_reader :account, :scope, :date

      def initialize(account:, scope: 'tax_document', date: 1.year.ago.to_date)
        @account = account
        @scope = scope
        @date = date
      end

      def process
        Statement.create(
          account: account,
          date: date,
          scope: scope,
          url: 'Very important document.pdf',
          name: report_name
        )
      end

      private

      def report_name
        case scope
        when 'tax_document'
          "#{date.year} 1099 Form (#{account.mask.to_s.rjust(4, '0')})"
        when 'monthly'
          date.strftime('%b - %Y')
        end
      end
    end
  end
end
