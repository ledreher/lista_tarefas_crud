import 'package:flutter/material.dart';

import '../database/task_database.dart';
import '../models/task.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _searchIdController = TextEditingController();

  List<Task> _tasks = [];
  Task? _searchedTask;
  Task? _editingTask;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _searchIdController.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    setState(() => _isLoading = true);
    final tasks = await TaskDatabase.instance.getAllTasks();
    setState(() {
      _tasks = tasks;
      _isLoading = false;
    });
  }

  Future<void> _saveTask() async {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();

    if (title.isEmpty || description.isEmpty) {
      _showMessage('Preencha titulo e descricao.');
      return;
    }

    if (_editingTask == null) {
      await TaskDatabase.instance.createTask(
        Task(title: title, description: description),
      );
      _showMessage('Tarefa criada com sucesso.');
    } else {
      await TaskDatabase.instance.updateTask(
        _editingTask!.copyWith(
          title: title,
          description: description,
        ),
      );
      _showMessage('Tarefa atualizada com sucesso.');
    }

    _clearForm();
    await _loadTasks();
  }

  Future<void> _searchTaskById() async {
    final id = int.tryParse(_searchIdController.text.trim());

    if (id == null) {
      _showMessage('Digite um ID valido.');
      return;
    }

    final task = await TaskDatabase.instance.getTaskById(id);
    setState(() => _searchedTask = task);

    if (task == null) {
      _showMessage('Nenhuma tarefa encontrada com esse ID.');
    }
  }

  Future<void> _toggleDone(Task task, bool? value) async {
    await TaskDatabase.instance.updateTask(
      task.copyWith(isDone: value ?? false),
    );
    await _loadTasks();
  }

  Future<void> _deleteTask(int id) async {
    await TaskDatabase.instance.deleteTask(id);

    if (_editingTask?.id == id) {
      _clearForm();
    }

    if (_searchedTask?.id == id) {
      setState(() => _searchedTask = null);
    }

    _showMessage('Tarefa removida com sucesso.');
    await _loadTasks();
  }

  void _startEditing(Task task) {
    setState(() {
      _editingTask = task;
      _titleController.text = task.title;
      _descriptionController.text = task.description;
    });
  }

  void _clearForm() {
    setState(() {
      _editingTask = null;
      _titleController.clear();
      _descriptionController.clear();
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Tarefas'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildForm(),
            const SizedBox(height: 24),
            _buildSearchById(),
            const SizedBox(height: 24),
            Text(
              'Todas as tarefas',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            _buildTaskList(),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _editingTask == null ? 'Criar tarefa' : 'Atualizar tarefa',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _titleController,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Titulo',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _descriptionController,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Descricao',
          ),
          minLines: 2,
          maxLines: 4,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _saveTask,
                icon: Icon(_editingTask == null ? Icons.add : Icons.save),
                label: Text(_editingTask == null ? 'Criar' : 'Salvar'),
              ),
            ),
            if (_editingTask != null) ...[
              const SizedBox(width: 8),
              IconButton.outlined(
                onPressed: _clearForm,
                tooltip: 'Cancelar edicao',
                icon: const Icon(Icons.close),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildSearchById() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Buscar por ID',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchIdController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'ID da tarefa',
                ),
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _searchTaskById,
              tooltip: 'Buscar tarefa',
              icon: const Icon(Icons.search),
            ),
          ],
        ),
        if (_searchedTask != null) ...[
          const SizedBox(height: 12),
          _TaskTile(
            task: _searchedTask!,
            onChanged: (value) => _toggleDone(_searchedTask!, value),
            onEdit: () => _startEditing(_searchedTask!),
            onDelete: () => _deleteTask(_searchedTask!.id!),
          ),
        ],
      ],
    );
  }

  Widget _buildTaskList() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_tasks.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('Nenhuma tarefa cadastrada.')),
      );
    }

    return Column(
      children: _tasks.map((task) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _TaskTile(
            task: task,
            onChanged: (value) => _toggleDone(task, value),
            onEdit: () => _startEditing(task),
            onDelete: () => _deleteTask(task.id!),
          ),
        );
      }).toList(),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.onChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final Task task;
  final ValueChanged<bool?> onChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Checkbox(
          value: task.isDone,
          onChanged: onChanged,
        ),
        title: Text(
          '#${task.id} - ${task.title}',
          style: TextStyle(
            decoration: task.isDone ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(task.description),
        trailing: Wrap(
          spacing: 4,
          children: [
            IconButton(
              onPressed: onEdit,
              tooltip: 'Editar',
              icon: const Icon(Icons.edit),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: 'Excluir',
              icon: const Icon(Icons.delete),
            ),
          ],
        ),
      ),
    );
  }
}
