require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateTaxFiling do
  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }
  let_it_be(:partner) { account.users.second }
  let_it_be(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve).to have_attributes(
          tax_filing: nil,
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'creates a new tax_filing record if one does not already exist' do
        expect { subject.resolve }.to change(::TaxFiling, :count).by(1)
      end

      context 'when a filing already exists' do
        let!(:tax_filing) do
          create(
            :tax_filing,
            user: user,
            year: TaxFiling.current_filing_year,
            filing_type: TaxFiling::JOINT_FILING_KEY
          )
        end

        it 'returns the existing filing' do
          expect { subject.resolve }.to_not change(::TaxFiling, :count)
          expect(subject.resolve.tax_filing.id).to eq tax_filing.id
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
    mutation createTaxFiling($input: CreateTaxFilingInput!) {
      createTaxFiling(input: $input) {
        taxFiling {
          year
          status
          filingType
        }
        errors {
          path
          message
        }
      }
    }
  GRAPHQL

    let(:response) do
      mutation(mutation_string, variables: { input: {} }, context: ctx)
    end

    it 'should return the expected response' do
      expect(response.data['createTaxFiling']).to eq(
        {
          'taxFiling' => {
            'year' => (Date.today.year - 1),
            'status' => 'NOT_STARTED',
            'filingType' => nil
          },
          'errors' => []
        }
      )
    end
  end
end
