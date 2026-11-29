const stripeSandboxMode = 'stripe_sandbox';
const stripeLiveMode = 'stripe_live';

bool isStripePaymentMode(Object? mode) =>
    mode == stripeSandboxMode || mode == stripeLiveMode;

bool isOnlinePaymentMode(Object? mode) =>
    isStripePaymentMode(mode) || mode == 'toyyibpay_sandbox';

String paymentMethodLabel(String mode) => switch (mode) {
  stripeLiveMode => 'Stripe',
  stripeSandboxMode => 'Stripe simulation',
  'toyyibpay_sandbox' => 'ToyyibPay simulation',
  'manual' => 'Manual payment',
  'demo' => 'No payment required',
  'sandbox' => 'All simulated payments',
  '' => 'Payment method unavailable',
  _ => mode,
};

String paymentStatusLabel(String status) => switch (status) {
  'paid' => 'Paid',
  'pending' => 'Pending',
  'expired' => 'Expired',
  'not_required' => 'Not required',
  'needs_review' => 'Needs review',
  'refunded' => 'Refunded',
  '' => 'Unknown',
  _ => status,
};
