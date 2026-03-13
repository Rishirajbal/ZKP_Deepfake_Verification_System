pragma circom 2.2.3;

template fib(n) {
    signal input fib1;
    signal input fib2;
    signal output fibn;

    signal fibs[n+1];

    fibs[0] <== fib1;
    fibs[1] <== fib2;

    for (var i = 2; i <= n; i++) {
        fibs[i] <== fibs[i-1] + fibs[i-2];
    }

    fibn <== fibs[n];
}

component main = fib(1000);
