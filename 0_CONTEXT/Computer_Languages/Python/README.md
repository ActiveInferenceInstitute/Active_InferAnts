# Active Inference in Python

The reference port: a student that learns from a teacher, as a partially observable
Markov decision process.

## Files

- [`Student_Teacher.py`](Student_Teacher.py): the student, the teacher and the demo
- [`test_student_teacher.py`](test_student_teacher.py): its tests
- [`teacher_wrapper.py`](teacher_wrapper.py): a wrapper for a shared library built from the C teacher model; not checked
- [`config_manager.py`](config_manager.py): configuration files
- [`serializer.py`](serializer.py): saving and loading models
- [`requirements.txt`](requirements.txt): the packages
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs Python 3 with NumPy, SciPy and Matplotlib. `run.sh` installs them.

```bash
./run.sh
```

The plots go to `output/`. To run the tests, use `python3 test_student_teacher.py`.

## License

CC BY 4.0
