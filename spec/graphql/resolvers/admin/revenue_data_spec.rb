require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::RevenueData do
  let(:admin) { create(:admin) }
  let!(:rev_data) { create(:revenue_data) }
  let!(:other_rev_data) { create(:revenue_data, reporting_month: 1.month.ago) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, field: nil, context: ctx) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq []
      end
    end

    context 'with an authenticated admin' do
      it 'returns all by default' do
        expect(subject.resolve).to contain_exactly(rev_data, other_rev_data)
      end

      it 'can be filtered by reporting month' do
        expect(
          subject.resolve(reporting_month: rev_data.reporting_month)
        ).to eq [rev_data]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminRevenueData($reportingMonth: ISO8601Date) {
          adminRevenueData(reportingMonth: $reportingMonth) {
            id
          }
        }
      GRAPHQL

    let(:response) { query(query_string, variables: {}, context: ctx) }

    it 'should return the expected response' do
      expect(response.data['adminRevenueData']).to(
        eq ([{ 'id' => rev_data.id.to_s }, { 'id' => other_rev_data.id.to_s }])
      )
    end
  end
end
