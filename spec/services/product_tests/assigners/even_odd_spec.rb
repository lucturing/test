require 'rails_helper'

RSpec.describe ProductTests::Assigners::EvenOdd do
  describe '#assign' do
    subject { described_class.new(test: test, participant: participant) }
    let!(:test) { create :product_test, variants: %w[a b] }
    let!(:participant) { create :account }

    context 'with an even ID attribute' do
      before { participant.id = 2 }
      it "assigns to the test's first variant" do
        expect { subject.assign }.to(
          change { participant.product_test_assignments.count }.by(1)
        )
        expect(participant.product_test_assignments.last).to have_attributes(
          variant: 'a'
        )
      end
    end

    context 'with an odd ID attribute' do
      before { participant.id = 3 }
      it "assigns to the test's second variant" do
        expect { subject.assign }.to(
          change { participant.product_test_assignments.count }.by(1)
        )
        expect(participant.product_test_assignments.last).to have_attributes(
          variant: 'b'
        )
      end
    end
  end
end
