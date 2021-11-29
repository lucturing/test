RSpec.shared_examples 'a product testable model' do
  it { should have_many(:product_test_assignments) }
  it { should have_many(:product_tests) }

  describe '#active_product_test_assignments' do
    let(:upcoming_test) { create :product_test, :upcoming }
    let(:active_test) { create :product_test, :active }
    let(:other_active_test) { create :product_test, :active }
    let(:expired_test) { create :product_test, :expired }

    let!(:assignments) do
      tests = [upcoming_test, active_test, other_active_test, expired_test]
      tests.map do |pt|
        create(:product_test_assignment, participant: subject, product_test: pt)
      end
    end

    it 'only includes tests that are active right now' do
      expect(subject.active_product_test_assignments).to contain_exactly(
        assignments.second,
        assignments.third
      )
    end
  end
end
