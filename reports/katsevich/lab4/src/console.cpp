#include <cmath>
#include <iomanip>
#include <iostream>
#include <string>

extern "C" void eval_integer(const int* xy, double* result);
extern "C" void eval_real(const double* xy, double* result);

int main(int argc, char** argv) {
    if (argc == 2 && std::string(argv[1]) == "--test") {
        struct Case { int x,y; double expected; };
        const Case cases[] = {{6,4,79},{-7,1,-2.2},{2,3,-5},{5,4,44},{-3,-2,20}};
        bool pass = true;
        for (auto c : cases) {
            int ints[] = {c.x,c.y}; double reals[] = {double(c.x),double(c.y)};
            double a,b; eval_integer(ints,&a); eval_real(reals,&b);
            bool ok = std::abs(a-c.expected)<1e-10 && std::abs(b-c.expected)<1e-10;
            std::cout << c.x << ' ' << c.y << " int=" << a << " real=" << b
                      << " expected=" << c.expected << (ok?" PASS":" FAIL") << '\n';
            pass &= ok;
        }
        const double fractional[][3] = {{5.5,4.25,75.25},{-5.5,-0.5,2.0},{1.5,2.5,-4.75}};
        for (const auto& c : fractional) {
            double got; eval_real(c,&got);
            // Expected values are independently specified in the table.
            bool ok = std::abs(got-c[2])<1e-10;
            std::cout << c[0] << ' ' << c[1] << " real=" << got << " expected=" << c[2]
                      << (ok?" PASS":" FAIL") << '\n';
            pass &= ok;
        }
        return pass?0:1;
    }
    int mode;
    double result;
    std::cout << "1 - integer, 2 - real: ";
    if (!(std::cin >> mode)) return 1;
    std::cout << "Enter x and y: ";
    if (mode == 1) {
        int v[2];
        if (!(std::cin >> v[0] >> v[1])) return 1;
        eval_integer(v,&result);
    } else if (mode == 2) {
        double v[2];
        if (!(std::cin >> v[0] >> v[1]) || !std::isfinite(v[0]) || !std::isfinite(v[1])) return 1;
        eval_real(v,&result);
    } else return 1;
    std::cout << std::setprecision(15) << "Result: " << result << '\n';
}
