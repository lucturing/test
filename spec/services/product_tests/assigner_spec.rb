require 'rails_helper'

RSpec.describe ProductTests::Assigner do
  let(:test_name) { 'free_puppies' }
  let(:scope) { 'account' }
  let(:variants) { %i[a b] }
  let(:assignment_method) { %w[even_odd multivariant].sample }
  let(:test) do
    create :product_test,
           :active,
           scope: scope,
           name: test_name,
           assignment_method: assignment_method,
           variants: variants
  end
  let(:participant) { create :account }

  subject { described_class.new(scope: scope, participant: participant) }

  describe '#process' do
    context 'participant already assigned to this test' do
      let!(:preexisting) do
        create :product_test_assignment,
               participant: participant,
               product_test: test
      end
      it 'does not reassign the participant to a test' do
        expect { subject.process }.to(
          change { participant.reload.product_test_assignments }.from(
            [an_object_having_attributes(product_test: test)]
          )
        )
      end
    end

    context 'even_odd test' do
      let(:assignment_method) { 'even_odd' }
      it 'assigns the participant to a test' do
        expect { subject.process }.to(
          change { participant.reload.product_test_assignments }
            .from([])
            .to([an_object_having_attributes(product_test: test)])
        )
      end
    end

    context 'multivariant test' do
      let(:assignment_method) { 'multivariant' }
      it 'assigns the participant to a test' do
        expect { subject.process }.to(
          change { participant.reload.product_test_assignments }
            .from([])
            .to([an_object_having_attributes(product_test: test)])
        )
      end
    end
  end
end
