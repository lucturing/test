require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateRevenueData do
  let(:admin) { create(:admin) }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:this_month) { Date.current.beginning_of_month }
  let(:resolve) { subject.resolve(**params) }
  let(:params) do
    {
      reporting_month: this_month.iso8601,
      gross_interchange_in_cents: 100,
      interest_in_cents: 200,
      net_interchange_in_cents: 300,
      offers_affiliate_revenue_in_cents: 400,
      offers_conversion_count: 50,
      offers_payout_price_in_cents: 600,
      paid_ad_spend_in_cents: 650,
      processing_volume_in_cents: 700,
      zeta_interchange_in_cents: 800
    }
  end

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { resolve }.to_not raise_error
    end

    context 'without a logged in admin' do
      let(:context) { { current_admin: nil } }

      it 'returns an error' do
        expect(resolve).to eq OpenStruct.new(
             revenue_data: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in admin' do
      context 'new record' do
        it 'creates new record' do
          expect { subject.resolve(**params) }.to(
            change { RevenueData.count }.by(1)
          )
        end

        it 'returns expected response' do
          expect(subject.resolve(**params)).to have_attributes(
            errors: [],
            revenue_data:
              an_object_having_attributes(
                reporting_month: this_month,
                gross_interchange_in_cents: 100,
                interest_in_cents: 200,
                net_interchange_in_cents: 300,
                offers_affiliate_revenue_in_cents: 400,
                offers_conversion_count: 50,
                offers_payout_price_in_cents: 600,
                paid_ad_spend_in_cents: 650,
                processing_volume_in_cents: 700,
                zeta_interchange_in_cents: 800
              )
          )
        end
      end

      context 'existing record' do
        let!(:existing) do
          create(:revenue_data, reporting_month: this_month.iso8601)
        end

        it 'does not create a new record' do
          expect { subject.resolve(**params) }.to_not(
            change { RevenueData.count }
          )
        end

        it 'returns expected response' do
          expect(
            subject.resolve(**params.merge(interest_in_cents: 999))
          ).to have_attributes(
            errors: [],
            revenue_data:
              an_object_having_attributes(
                id: existing.id,
                reporting_month: this_month,
                gross_interchange_in_cents: 100,
                interest_in_cents: 999,
                net_interchange_in_cents: 300,
                offers_affiliate_revenue_in_cents: 400,
                offers_conversion_count: 50,
                offers_payout_price_in_cents: 600,
                paid_ad_spend_in_cents: 650,
                processing_volume_in_cents: 700,
                zeta_interchange_in_cents: 800
              )
          )
        end
      end

      context 'invalid data' do
        it 'returns errors' do
          expect(
            subject.resolve(**params.merge(reporting_month: nil))
          ).to have_attributes(
            errors: [
              { message: "can't be blank", path: %w[attributes reportingMonth] }
            ],
            revenue_data: nil
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation adminCreateRevenueData($input: CreateRevenueDataInput!) {
        adminCreateRevenueData(input: $input) {
          revenueData {
            id
            reportingMonth
            grossInterchangeInCents
            interestInCents
            netInterchangeInCents
            offersAffiliateRevenueInCents
            offersConversionCount
            offersPayoutPriceInCents
            paidAdSpendInCents
            processingVolumeInCents
            zetaInterchangeInCents
          }

          errors {
            path
            message
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(mutation_string, variables: { input: params }, context: context)
    end

    it 'should return the expected response' do
      result = response.data

      expect(result).to eq(
        'adminCreateRevenueData' => {
          'errors' => [],
          'revenueData' => {
            'id' => RevenueData.last.id.to_s,
            'reportingMonth' => this_month.iso8601,
            'grossInterchangeInCents' => 100,
            'interestInCents' => 200,
            'netInterchangeInCents' => 300,
            'offersAffiliateRevenueInCents' => 400,
            'offersConversionCount' => 50,
            'offersPayoutPriceInCents' => 600,
            'paidAdSpendInCents' => 650,
            'processingVolumeInCents' => 700,
            'zetaInterchangeInCents' => 800
          }
        }
      )
    end
  end
end
